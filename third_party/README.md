# Сторонний код в репозитории

Эти копии хранятся здесь, чтобы WeckMax собирался без чужих репозиториев. Авторские лицензии лежат рядом с кодом, удалять их нельзя.

| Папка | Источник | Версия | Лицензия |
|---|---|---|---|
| `third_party/kolibri` | pub.dev, пакет `kolibri` | 0.1.7 | MIT |
| `third_party/kolibri/kolibri-net` | KometTeam/kolibri | `dart-v0.1.7` | MIT или Apache-2.0 |
| `third_party/flutter_webrtc` | KometTeam/flutter-webrtc | `8fcca4e` | MIT |
| `native/crypto-core` | KometTeam/crypto-core | `6e5dc4f` | MIT |
| `push-site` | KometTeam/komet-ios-push | `48dbad7` | MIT |

Изменения: `kolibri-net` подключается по локальному пути, удалены примеры и документация плагинов, сайт уведомлений переименован и работает из подпапки.

`third_party/kolibri/rust/Cargo.lock` закрепляет все Rust-версии. Обновлять его нужно осознанно (`cargo update`), `libc` держать не ниже 0.2.192: в 0.2.190 и 0.2.191 нет функций, которые нужны на iOS.
