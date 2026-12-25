# Уведомления WeckMax

Статическое веб-приложение, которое показывает уведомления MAX на iPhone и iPad, если WeckMax установлен без сертификата с push. Публикуется на GitHub Pages workflow `push-site.yml`: https://s1mwave.github.io/weckmax/

Страница не обращается к серверам MAX и не видит токен аккаунта. Она создаёт подписку Web Push и передаёт её в приложение ссылкой `weckmax://webpush?endpoint=…&p256dh=…&auth=…`. Регистрирует подписку сам WeckMax. По нажатию на уведомление открывается `weckmax://open?chatId=…`, `?userId=…` или `?callerId=…`.

Все пути относительные, поэтому сайт работает и в подпапке, и в корне домена. При переезде поменяйте `kWebPushSiteUrl` в `web_push_screen.dart` и адрес в текстах `webPushInstallBody`.

Папка `plus` — такая же страница для отдельной версии WeckMax+ (ветка `plus`): https://s1mwave.github.io/weckmax/plus/. У неё свои ссылки `weckmaxplus://`, иконка, кэш и подписка; стили и шрифты общие. Правки в `app.js`, `sw.js` и HTML повторяйте в обеих копиях.

`VAPID_PUBLIC_KEY` в `app.js` и `sw.js` — публичный ключ MAX. Менять его нельзя: уведомления шлёт сервер MAX.

Основано на [komet-ios-push](https://github.com/KometTeam/komet-ios-push), лицензия MIT, см. [LICENSE](LICENSE). Шрифты Inter и Unbounded — SIL OFL 1.1, см. [fonts/LICENSE](fonts/LICENSE).
