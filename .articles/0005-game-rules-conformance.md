# TASK-0005: соответствие цифровой игры правилам «Коллабикс»

TASK-0005 закрывает разрыв между красивой realtime-комнатой и фактическими правилами игры. После TASK-0017 у нас уже был HTML5/WebSocket-экран, но для продукта важнее другое: сервер должен доказуемо соблюдать механику Виктории Викторовой, а не просто показывать обновления.

Первый слой — инварианты поля. В тестах зафиксировано 40 обычных карточек на каждом уровне `local`, `city`, `federal`, `global`; 12 специальных клеток на поле; 12 seeded special cards. Типы спецклеток могут повторяться, потому что на поле уже есть повторные `swap_card` и `double_chips`; задача была про 12 клеток, а не про 12 уникальных механик.

Второй слой — время хода. Сервер остаётся источником правды: обычный ход длится 5 минут, `challenge` — 2 минуты, `team_collab` — 7 минут. Просроченный ход отклоняется через `GameEngineService::GameError`, поэтому клиент не может “доиграть” ход после дедлайна только за счёт локального UI.

Третий слой — голосование. До задачи в коде был скрытый перекос: `CollaborationVote.after_create` уже начислял фишку автору выбранной идеи, а `GameEngineService#next_round!` дополнительно начислял фишку победителю раунда. Это создавало winner-бонус поверх правил. Теперь фишка начисляется ровно за валидный голос, повторный голос в одном раунде запрещён, голос за свою идею запрещён.

Четвёртый слой — финальная договорённость. Старый флаг `agreement_signed` включался после действия одной стороны, хотя продуктовая формулировка требует зафиксировать договорённость между игроками. Добавлено поле `agreement_confirmations`: первая сторона сохраняет подтверждение и текст, но договорённость ещё не считается подписанной; после подтверждения второй стороны включается legacy-флаг `agreement_signed`, проставляется `agreement_signed_at`, и обе стороны получают бонусные фишки.

Для совместимости внешний API не ломался: `agreement_signed` остаётся в payload и теперь означает полное двустороннее подтверждение. Дополнительно в snapshot/API передаётся `agreement_confirmations`, а broadcast-событие различает промежуточное `agreement_confirmation_recorded` и финальное `agreement_signed`.

Проверка выполнялась на model, service, request и documentation уровнях:

```bash
RAILS_ENV=test rtk bundle exec rspec
rtk bundle exec rubocop --cache false
rtk bundle exec brakeman
rtk bundle exec vite build
rtk ruby scripts/check_docs.rb --all
rtk docker build -t collabix:task-0005 .
rtk docker run --rm -e SECRET_KEY_BASE_DUMMY=1 collabix:task-0005 bin/rails runner "puts [GameEngineService::SPECIAL_CELLS.size, GameEngineService::TIME_LIMITS[:default], Card::SPECIAL_TYPES.include?('team_collab')].join(' | ')"
```

Фактический результат: полный RSpec — 172 examples, 0 failures; RuboCop — 180 files, no offenses; docs audit — passed; Docker image build и DB-free runtime smoke — passed. Brakeman по-прежнему сообщает только weak EOLRails warning для Rails 7.2.3; это старый maintenance-риск и он изолирован в TASK-0013.

Ограничение: задача фиксирует серверную трактовку MVP. Если автор игры уточнит, что winner должен получать отдельную фишку помимо голосов, это будет новое продуктовое решение и его нужно оформить отдельным ADR/изменением. Сейчас выбран более буквальный вариант: каждый голос даёт одну фишку выбранной чужой идее.

Следующий шаг — использовать стабильный game API в пользовательских сценариях: договорные шаблоны в TASK-0006, чат/обратная связь в TASK-0008 и дальнейшая полировка web MVP.
