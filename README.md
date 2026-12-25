<img src="assets/komet_icon.png" width="100" alt="WeckMax">

**WeckMax+** (ветка `plus`) — отдельная версия WeckMax: ставится рядом с основной (`ru.weckmax.plus`), ссылки приложения `weckmaxplus://`.

Чего нет в основной:

- «Нечиталка» отдельно для каждого чата: профиль чата → меню → «Нечиталка»;
- лента удалённых сообщений из всех чатов: настройки → WeckMax → «Удалённые сообщения»;
- личные заметки о людях: профиль → меню → «Добавить заметку».

# WeckMax

Неофициальный iOS-клиент мессенджера MAX. Изменённая версия (форк) [Komet](https://github.com/KometTeam/Komet) 0.5.24, тег `v0.5.0-dev.24`, коммит `c74caa8`. Изменения внесены в декабре 2026 года.

Проект не связан ни с командой Komet, ни с разработчиками MAX. Об ошибках форка не пишите авторам Komet.

## Отличия от Komet

- своё имя, иконка и основной цвет;
- свой Bundle ID `ru.weckmax.plus` и App Group `group.ru.weckmax.plus`, поэтому ставится рядом с Komet;
- отключена проверка обновлений с сервера Komet;
- в CI оставлены только тесты и сборка iOS;
- свои копии библиотек (`third_party`, `native`), сайт уведомлений (`push-site`) и документы: для сборки и работы серверы и репозитории Komet не нужны.

Сквозное шифрование и распознавание собеседника в звонках совместимы с Komet.

## Сборка

GitHub → Actions → **WeckMax IPA** → Run workflow. Готовые файлы лежат в артефактах `weckmax-ios-unsigned` и `weckmax-ios-pseudosigned`. IPA нужно подписать своим сертификатом. Подробности о подписи и меню «Поделиться» — в [ios/SHARING.md](ios/SHARING.md).

Локально на macOS:

```console
$ flutter pub get
$ flutter build ios --release --no-codesign
```

Иконки пересобираются командой `python tool/make_weckmax_icons.py` (нужен Pillow).

## Документы

[Конфиденциальность](PRIVACY.md) · [Условия](TERMS.md) · [Сторонний код](third_party/README.md)

## Лицензия

[GPL-3.0](LICENSE), как и у Komet. При передаче IPA другим людям нужно дать им и исходный код этой версии.
