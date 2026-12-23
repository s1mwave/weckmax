import json
import pathlib

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parent.parent
RUNNER = ROOT / "ios" / "Runner"
APP_ICON = RUNNER / "Assets.xcassets" / "AppIcon.appiconset"
SIZE = 1024
SCALE = 4
START = (124, 58, 237)
END = (34, 211, 238)
LETTER = [(196, 330), (352, 716), (512, 420), (672, 716), (828, 330)]
STROKE = 104


def letter_mask():
    canvas = Image.new("L", (SIZE * SCALE, SIZE * SCALE), 0)
    draw = ImageDraw.Draw(canvas)
    points = [(x * SCALE, y * SCALE) for x, y in LETTER]
    draw.line(points, fill=255, width=STROKE * SCALE)
    radius = STROKE * SCALE // 2
    for x, y in points:
        draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=255)
    return canvas.resize((SIZE, SIZE), Image.LANCZOS)


def gradient(start, end):
    ramp = Image.linear_gradient("L").resize((SIZE, SIZE))
    diagonal = Image.blend(ramp, ramp.transpose(Image.ROTATE_90), 0.5)
    return Image.composite(
        Image.new("RGB", (SIZE, SIZE), end),
        Image.new("RGB", (SIZE, SIZE), start),
        diagonal,
    )


def transparent(fill, mask):
    image = fill.convert("RGBA")
    image.putalpha(mask)
    return image


def flatten(foreground, background):
    image = background.convert("RGBA")
    image.alpha_composite(foreground)
    return image.convert("RGB")


def resized(image, size):
    return image.resize((size, size), Image.LANCZOS)


def main():
    mask = letter_mask()
    white = Image.new("RGB", (SIZE, SIZE), (255, 255, 255))
    black = Image.new("RGB", (SIZE, SIZE), (0, 0, 0))
    colour = gradient(START, END)
    letter = transparent(white, mask)
    shadow_mask = ImageChops.offset(mask.filter(ImageFilter.GaussianBlur(26)), 0, 18)
    shadow = transparent(black, shadow_mask.point(lambda value: value * 80 // 255))
    primary = flatten(letter, flatten(shadow, colour))
    minimal = flatten(letter, black)

    transparent(colour, mask).save(ROOT / "assets" / "komet.png")
    primary.save(ROOT / "assets" / "komet_icon.png")
    resized(letter, 512).save(ROOT / "assets" / "meteor.png")
    resized(minimal, 512).save(ROOT / "assets" / "meteor_icon.png")

    for path in APP_ICON.glob("Icon-App-*x*@*x.png"):
        if "Dark" in path.name or "Tinted" in path.name:
            continue
        with Image.open(path) as current:
            width = current.width
        resized(primary, width).save(path)
    transparent(colour, mask).save(APP_ICON / "Icon-App-Dark-1024x1024@1x.png")
    letter.save(APP_ICON / "Icon-App-Tinted-1024x1024@1x.png")

    for path in RUNNER.glob("MinimalIcon*.png"):
        with Image.open(path) as current:
            width = current.width
        resized(minimal, width).save(path)

    names = {
        item["filename"]
        for item in json.loads((APP_ICON / "Contents.json").read_text())["images"]
        if "filename" in item
    }
    missing = sorted(name for name in names if not (APP_ICON / name).is_file())
    if missing:
        raise SystemExit(f"Missing icons: {missing}")


if __name__ == "__main__":
    main()
