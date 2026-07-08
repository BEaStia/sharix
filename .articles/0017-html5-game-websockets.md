# TASK-0017: HTML5-комната игры и надёжная доставка realtime-событий

TASK-0017 закрывает практический слой цифровой игры: игрок открывает комнату в браузере, видит состояние комнаты, участников, ход, таблицу лидеров и WebSocket-статус без ручного обновления страницы. Это не отдельная мини-игра на клиенте, а browser-native экран поверх серверной state machine.

Главное решение — не дублировать правила игры в React. Клиент получает `GameRoomSnapshot`, а сервер остаётся единой точкой правды для статусов, таймеров, голосования, финального раунда и модераторских действий. Для подписки используется `GameRoomChannel`, а для ручного восстановления состояния остаётся endpoint `/game/:id/state`.

Во время работы стало видно, что прямой `ActionCable.server.broadcast` недостаточен для продукта: состояние в базе может измениться, а broadcast потеряться из-за сбоя Redis, ActionCable или worker-слоя. Поэтому в рамках задачи добавлен первый outbox-инкремент: `GameRoomBroadcaster` теперь создаёт `OutboxEvent`, а `OutboxEventProcessorJob` доставляет `game_room.broadcast` и помечает событие как `delivered` или `failed`.

Outbox намеренно ограничен игровыми broadcast-событиями. Telegram, LLM-request metadata и second-brain/task workflow вынесены в TASK-0023, потому что у них другие требования к payload, идемпотентности и приватности. Это решение зафиксировано в ADR-0003, а риск лишних данных в outbox payload — в RISK-0003.

Пользовательский экран также доведён до нормального состояния: убраны технические строки вроде `websocket`, `ActionCable`, `chips`, `#undefined`, сырые enum-уровни `local`; добавлены русские статусы, подсказки по пресетам комнаты 2/4/6 и человекочитаемое состояние подключения — «Сеть подключена!».

Проверка выполнялась на нескольких уровнях. RSpec проверяет канал подписки, outbox delivery, state-resync endpoint, игровые таймеры и основной web-flow. Playwright smoke прошёл по сценарию: открыть `/game`, создать комнату на 2 участников, перейти в live room и проверить русификацию, WebSocket-статус, участников, состояние комнаты и отсутствие старых артефактов `0 chips`, `#undefined`, `local`, `websocket`, `ActionCable`.

Команды проверки:

```bash
RAILS_ENV=test rtk bundle exec rspec
rtk bundle exec rubocop --cache false
rtk bundle exec brakeman
rtk bundle exec vite build
rtk ruby scripts/check_docs.rb --all
rtk docker build -t collabix:task-0017 .
rtk docker run --rm -e SECRET_KEY_BASE_DUMMY=1 collabix:task-0017 bin/rails runner "puts [GameRoomBroadcaster.name, OutboxEvent.name, OutboxEventProcessorJob.name, GameRoomChannel.name].join(' | ')"
```

Фактический результат: RSpec — 165 examples, 0 failures; RuboCop — no offenses; Vite build — passed; docs audit — passed; Docker image build и runtime smoke — passed. Brakeman остался с одним известным weak EOLRails warning для Rails 7.2.3, уже вынесенным в TASK-0013.

Ограничение: browser QA через in-app browser в текущей среде не стартует из-за ошибки sandbox metadata, поэтому визуальная проверка выполнена внешним Playwright с явного разрешения. Скриншоты smoke-проверки сохранены во временных файлах `/private/tmp/collab-task-0017-game-lobby.png` и `/private/tmp/collab-task-0017-game-room.png`.

Следующий шаг — расширить outbox на Telegram и task workflow в TASK-0023, но только после отдельного payload contract и идемпотентности для каждого типа side effect.
