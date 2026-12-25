import pathlib

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
IMAGES = ROOT / ".github" / "images"
FONTS = ROOT / "assets" / "fonts"
SCALE = 2
BACKGROUND = (13, 11, 24)
VIOLET = (124, 58, 237)
CYAN = (34, 211, 238)
PINK = (190, 24, 93)
ORANGE = (251, 146, 60)


def font(name, size, weight):
    face = ImageFont.truetype(str(FONTS / name), size * SCALE)
    axes = face.get_variation_axes()
    face.set_variation_by_axes(
        [weight if axis["maximum"] >= 700 else axis["default"] for axis in axes]
    )
    return face


def glow(canvas, centre, radius, colour, strength):
    layer = Image.new("L", canvas.size, 0)
    x, y, r = (value * SCALE for value in (*centre, radius))
    ImageDraw.Draw(layer).ellipse((x - r, y - r, x + r, y + r), fill=strength)
    layer = layer.filter(ImageFilter.GaussianBlur(r * 0.55))
    canvas.paste(Image.new("RGB", canvas.size, colour), mask=layer)


def place_icon(canvas, path, centre, size, angle):
    side = size * SCALE
    icon = Image.open(path).convert("RGB").resize((side, side), Image.LANCZOS)
    mask = Image.new("L", (side * 2, side * 2), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, side * 2 - 1, side * 2 - 1), radius=int(side * 0.45), fill=255
    )
    icon.putalpha(mask.resize((side, side), Image.LANCZOS))
    icon = icon.rotate(angle, Image.BICUBIC, expand=True)
    left = centre[0] * SCALE - icon.width // 2
    top = centre[1] * SCALE - icon.height // 2
    shadow = Image.new("L", canvas.size, 0)
    shadow.paste(icon.getchannel("A").point(lambda a: a * 150 // 255), (left, top + 14 * SCALE))
    shadow = shadow.filter(ImageFilter.GaussianBlur(22 * SCALE))
    canvas.paste(Image.new("RGB", canvas.size, (0, 0, 0)), mask=shadow)
    canvas.paste(icon, (left, top), icon)


def banner(width, height, icons, title, lines, glows, output):
    canvas = Image.new("RGB", (width * SCALE, height * SCALE), BACKGROUND)
    for item in glows:
        glow(canvas, *item)
    for item in icons:
        place_icon(canvas, *item)
    draw = ImageDraw.Draw(canvas)
    middle = height // 2
    draw.text((80 * SCALE, (middle - 30) * SCALE), title, font=font("Unbounded.ttf", 76, 800), fill=(255, 255, 255), anchor="ls")
    for index, line in enumerate(lines):
        draw.text((84 * SCALE, (middle + 32 + index * 42) * SCALE), line, font=font("Inter.ttf", 29, 500), fill=(205, 200, 224), anchor="ls")
    canvas.resize((width, height), Image.LANCZOS).save(IMAGES / output, optimize=True)


def main():
    classic = IMAGES / "weckmax.png"
    plus = IMAGES / "weckmax-plus.png"
    both = ["Неофициальный клиент MAX для iPhone", "Две версии: обычная и WeckMax+"]
    for name, height in (("banner.png", 420), ("social.png", 640)):
        middle = height // 2
        banner(
            1280,
            height,
            [(plus, (1085, middle + 26), 200, -10), (classic, (900, middle - 14), 230, 8)],
            "WeckMax",
            both,
            [((820, 40), 230, VIOLET, 190), ((700, height), 150, CYAN, 70), ((1200, height), 240, PINK, 170), ((1290, 60), 130, ORANGE, 110)],
            name,
        )
    banner(
        1280,
        420,
        [(plus, (1010, 210), 250, -8)],
        "WeckMax+",
        ["Нечиталка по чатам, лента удалённых", "и заметки о людях"],
        [((960, 40), 240, PINK, 190), ((1240, 420), 230, ORANGE, 150)],
        "banner-plus.png",
    )


if __name__ == "__main__":
    main()
