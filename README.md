<img src="assets/komet_icon.png" width="100" alt="WeckMax">

# WeckMax

Неофициальный iOS-клиент мессенджера MAX. Изменённая версия (форк) [Komet](https://github.com/KometTeam/Komet) 0.5.24, тег `v0.5.0-dev.24`, коммит `c74caa8`. Изменения внесены в декабре 2026 года.

Проект не связан ни с командой Komet, ни с разработчиками MAX. Об ошибках форка не пишите авторам Komet.

## Отличия от Komet

- своё имя, иконка и основной цвет;
- свой Bundle ID `ru.weckmax.app` и App Group `group.ru.weckmax.app`, поэтому ставится рядом с Komet;
- отключена проверка обновлений с сервера Komet;
- в CI оставлены только тесты и сборка iOS.

Сквозное шифрование и распознавание собеседника в звонках совместимы с Komet.

## Сборка

GitHub → Actions → **WeckMax IPA** → Run workflow. Готовые файлы лежат в артефактах `weckmax-ios-unsigned` и `weckmax-ios-pseudosigned`. IPA нужно подписать своим сертификатом. Подробности о подписи и меню «Поделиться» — в [ios/SHARING.md](ios/SHARING.md).

Локально на macOS:

```console
$ git submodule update --init --recursive
$ flutter pub get
$ flutter build ios --release --no-codesign
```

Иконки пересобираются командой `python tool/make_weckmax_icons.py` (нужен Pillow).

## Лицензия

[GPL-3.0](LICENSE), как и у Komet. При передаче IPA другим людям нужно дать им и исходный код этой версии.
