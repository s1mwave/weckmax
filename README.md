<p align="center">
  <img src=".github/images/banner-plus.png" alt="WeckMax+: нечиталка по чатам, лента удалённых и заметки о людях">
</p>

<p align="center">
  <a href="https://github.com/s1mwave/weckmax/actions/workflows/build-ios.yml?query=branch%3Aplus"><img src="https://github.com/s1mwave/weckmax/actions/workflows/build-ios.yml/badge.svg?branch=plus" alt="Сборка IPA"></a>
  <a href="https://github.com/s1mwave/weckmax/actions/workflows/tests.yml?query=branch%3Aplus"><img src="https://github.com/s1mwave/weckmax/actions/workflows/tests.yml/badge.svg?branch=plus" alt="Тесты"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-BE185D" alt="Лицензия GPL-3.0"></a>
</p>

WeckMax+ — отдельная версия [WeckMax](https://github.com/s1mwave/weckmax/tree/main), неофициального клиента MAX для iPhone. Ставится рядом с обычной: у неё своя иконка, вход и настройки.

> [!WARNING]
> Проект неофициальный и не связан с разработчиками MAX. За сторонний клиент аккаунт могут заблокировать, поэтому не входите с основного номера.

## Чего нет в обычной версии

| Возможность | Где найти |
|:--|:--|
| **Нечиталка по чатам.** Скрывайте или показывайте прочтение отдельно для каждого чата. | Профиль чата → «⋮» → «Нечиталка» |
| **Лента удалённых.** Удалённые собеседниками сообщения из всех чатов в одном списке. | Настройки → WeckMax → «Удалённые сообщения» |
| **Заметки о людях.** Видны только вам и хранятся на телефоне. | Профиль → «⋮» → «Добавить заметку» |

Остальное — как в [обычной версии](https://github.com/s1mwave/weckmax/tree/main#возможности).

## Установка

1. Откройте [успешные сборки WeckMax+](https://github.com/s1mwave/weckmax/actions/workflows/build-ios.yml?query=branch%3Aplus+is%3Asuccess) и выберите верхнюю.
2. Внизу страницы, в разделе **Artifacts**, скачайте `weckmax-plus-ios-pseudosigned`. Нужен вход в GitHub, файлы хранятся 30 дней.
3. Распакуйте ZIP и подпишите IPA своим сертификатом, например в ESign. `ShareExtension` не удаляйте.

Уведомления настраиваются из приложения через [страницу WeckMax+](https://s1mwave.github.io/weckmax/plus/). Нужна iOS 16.4 или новее.

<details>
<summary>Для разработчиков</summary>

- Bundle ID `ru.weckmax.plus`, App Group `group.ru.weckmax.plus`, ссылки `weckmaxplus://`.
- Сборка на GitHub: Actions → **WeckMax IPA** → Run workflow → ветка `plus`.
- Сборка на Mac: `flutter pub get`, затем `flutter build ios --release --no-codesign`.
- Страницы уведомлений публикуются только из ветки `main`.

</details>

## Происхождение и лицензия

WeckMax+ — изменённая версия (форк) [Komet](https://github.com/KometTeam/Komet) 0.5.24, коммит `c74caa8`. Изменения внесены в декабре 2026 года. Об ошибках WeckMax+ не пишите авторам Komet, [сообщайте здесь](https://github.com/s1mwave/weckmax/issues/new/choose).

Код распространяется по лицензии [GPL-3.0](LICENSE). Если передаёте IPA другим людям, дайте им и исходный код этой версии.

[Конфиденциальность](PRIVACY.md) · [Условия](TERMS.md) · [Сторонний код](third_party/README.md)
