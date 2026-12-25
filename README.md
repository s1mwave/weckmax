<p align="center">
  <img src=".github/images/banner.png" alt="WeckMax: неофициальный клиент MAX для iPhone">
</p>

<p align="center">
  <a href="https://github.com/s1mwave/weckmax/actions/workflows/build-ios.yml?query=branch%3Amain"><img src="https://github.com/s1mwave/weckmax/actions/workflows/build-ios.yml/badge.svg?branch=main" alt="Сборка IPA"></a>
  <a href="https://github.com/s1mwave/weckmax/actions/workflows/tests.yml?query=branch%3Amain"><img src="https://github.com/s1mwave/weckmax/actions/workflows/tests.yml/badge.svg?branch=main" alt="Тесты"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-7C3AED" alt="Лицензия GPL-3.0"></a>
</p>

<p align="center">
  <a href="#две-версии">Версии</a> ·
  <a href="#возможности">Возможности</a> ·
  <a href="#установка">Установка</a> ·
  <a href="#уведомления">Уведомления</a> ·
  <a href="#сборка-из-исходников">Сборка</a>
</p>

WeckMax — клиент мессенджера MAX с открытым кодом. Без рекламы, сбора статистики и собственного сервера: приложение работает с MAX напрямую.

> [!WARNING]
> Проект неофициальный и не связан с разработчиками MAX. За сторонний клиент аккаунт могут заблокировать, поэтому не входите с основного номера.

## Две версии

Их можно поставить одновременно: у каждой своя иконка, вход и настройки.

| | <img src=".github/images/weckmax.png" width="72" alt=""><br>WeckMax | <img src=".github/images/weckmax-plus.png" width="72" alt=""><br>WeckMax+ |
|:--|:-:|:-:|
| Всё из раздела «Возможности» | ✅ | ✅ |
| Нечиталка отдельно для каждого чата | — | ✅ |
| Лента удалённых сообщений из всех чатов | — | ✅ |
| Личные заметки о людях | — | ✅ |
| Ветка | [`main`](https://github.com/s1mwave/weckmax/tree/main) | [`plus`](https://github.com/s1mwave/weckmax/tree/plus) |
| Скачать | [**IPA 0.5.24**](https://github.com/s1mwave/weckmax/releases/download/v0.5.24/WeckMax-0.5.24.ipa) | [**IPA 0.5.24**](https://github.com/s1mwave/weckmax/releases/download/plus-v0.5.24/WeckMax-Plus-0.5.24.ipa) |

## Возможности

- **Нечиталка.** Собеседник не видит, что вы прочитали сообщение, пока вы не ответите.
- **Удалённые и изменённые сообщения.** Можно сохранять то, что собеседник удалил, и смотреть историю правок.
- **Истории без следа.** Автор не видит вас среди зрителей, если вы не реагируете и не отвечаете.
- **Сквозное шифрование.** Включается в отдельном чате, у собеседника должен быть WeckMax или Komet.
- **Несколько аккаунтов**, папки, прокси и свои обои.
- **Меню «Поделиться».** Фото, файлы и ссылки уходят в чат, не открывая приложение.
- **Плагины.** Свои команды для чатов на JavaScript, [документация](PLUGINS.md).

## Установка

1. Скачайте IPA нужной версии из [таблицы](#две-версии) или со страницы [Releases](https://github.com/s1mwave/weckmax/releases).
2. Подпишите его своим сертификатом, например в ESign, и установите.
3. Не удаляйте `ShareExtension`: без него не будет меню «Поделиться».

Нужна iOS 15 или новее. Версии предварительные: на iPhone их ещё не проверяли.

Подробности о подписи — в [ios/SHARING.md](ios/SHARING.md).

## Уведомления

Обычные push-уведомления MAX в приложении не работают. Вместо них есть страница, которую добавляют на экран «Домой». Нужна iOS 16.4 или новее. Начните с настройки уведомлений в самом приложении: оно подскажет шаги и откроет нужную страницу.

- WeckMax: [s1mwave.github.io/weckmax](https://s1mwave.github.io/weckmax/)
- WeckMax+: [s1mwave.github.io/weckmax/plus](https://s1mwave.github.io/weckmax/plus/)

## Сборка из исходников

**На GitHub:** Actions → **WeckMax IPA** → Run workflow. Файлы появятся внизу страницы сборки, в разделе **Artifacts**, и хранятся 30 дней.

Чтобы выпустить релиз, поставьте на собранный коммит тег `v…` или `plus-v…` и добавьте в `main` описание `.github/releases/<тег>.md`.

**На Mac** нужны Flutter, Rust и Xcode:

```console
$ flutter pub get
$ flutter build ios --release --no-codesign
```

<details>
<summary>Что где лежит</summary>

| Папка | Содержимое |
|:--|:--|
| `lib` | приложение на Flutter |
| `ios` | проект Xcode и расширение «Поделиться» |
| `native`, `third_party` | шифрование, стикеры, протокол и звонки |
| `push-site` | страницы уведомлений |
| `plugin_sdk` | типы и схемы для плагинов |
| `test` | тесты |
| `tool` | служебные скрипты, в том числе иконки и обложки |

</details>

## Помощь проекту

Нашли ошибку — [расскажите о ней](https://github.com/s1mwave/weckmax/issues/new/choose). Не прикладывайте логи, номера телефонов и чужую переписку: в логах бывает токен входа.

## Происхождение и лицензия

WeckMax — изменённая версия (форк) [Komet](https://github.com/KometTeam/Komet) 0.5.24, коммит `c74caa8`. Изменения внесены в декабре 2026 года: свои имя, иконки и идентификаторы, своя страница уведомлений, без проверки обновлений Komet. Библиотеки лежат в этом репозитории, поэтому серверы Komet не нужны. Об ошибках WeckMax не пишите авторам Komet.

Код распространяется по лицензии [GPL-3.0](LICENSE). Если передаёте IPA другим людям, дайте им и исходный код этой версии.

[Конфиденциальность](PRIVACY.md) · [Условия](TERMS.md) · [Сторонний код](third_party/README.md)
