# TASK-0024: Telegram Mini App как оболочка web-игры

После обсуждения Telegram Games API стало понятно, что для Sharix важнее не отдельная игра со счётом, а запуск существующей web-комнаты внутри Telegram. Поэтому задача сделана как Mini App: Telegram остаётся входом и каналом уведомлений, а React/HTML5-игра продолжает работать поверх текущего Rails backend, WebSocket и `GameEngineService`.

Первый инкремент добавляет `/telegram-mini-app`. Эта страница загружает Telegram Web App SDK, берёт `window.Telegram.WebApp.initData`, отправляет его на сервер и после успешной проверки переводит игрока в `/game` с найденным или созданным `partner_id`. Если страницу открыть обычным браузером, она не падает, а показывает ручной режим со ссылками на игру и анкету.

Серверная часть вынесена в `TelegramMiniAppAuthenticator`. Сервис проверяет HMAC-подпись Telegram `initData`, срок действия `auth_date`, достаёт Telegram user payload и связывает его с `Partner` по `telegram_id`. Новый партнёр получает технический email `tg_<id>@clb.igor-pavlov.ru`, Telegram username и имя из профиля Telegram. Невалидные или старые данные не создают партнёра.

Бот больше не ведёт пользователя только во внешнюю web-платформу. Команда `/game` теперь отдаёт `web_app`-кнопки: если комнат нет — открывает Mini App без кода, если комнаты есть — открывает Mini App с `join_code`. Это сохраняет текущий игровой backend и убирает необходимость поддерживать отдельную Telegram-версию хода, голосования и финала.

Проверка первого инкремента:

```bash
RAILS_ENV=test bundle exec rspec spec/services/telegram_mini_app_authenticator_spec.rb spec/requests/web_telegram_mini_apps_spec.rb spec/services/telegram_bot_service_spec.rb spec/requests/web_games_spec.rb
RAILS_ENV=test bundle exec rubocop --cache false app/services/telegram_mini_app_authenticator.rb app/services/telegram_mini_app_url.rb app/controllers/web/telegram_mini_apps_controller.rb app/controllers/web/games_controller.rb app/services/telegram_bot_service.rb spec/services/telegram_mini_app_authenticator_spec.rb spec/requests/web_telegram_mini_apps_spec.rb spec/services/telegram_bot_service_spec.rb
bundle exec vite build
```

Фактический результат: целевые RSpec — 27 examples, 0 failures; RuboCop по изменённым Ruby-файлам — no offenses; Vite build — passed. Первый запуск RSpec внутри sandbox не смог подключиться к PostgreSQL на `127.0.0.1:5433`, поэтому тесты повторены вне sandbox с разрешением.

Ограничение: это ещё не полный продуктовый Mini App релиз. Нужно проверить сценарий в реальном Telegram-клиенте после настройки BotFather/Web App URL и решить, будет ли Mini App сразу автоприсоединять игрока к комнате по `join_code` или только предзаполнять код в лобби. Сейчас выбран безопасный вариант: код передаётся в лобби, а действие входа остаётся явным.
