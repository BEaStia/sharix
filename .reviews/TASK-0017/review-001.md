---
id: REVIEW-0017-001
task: TASK-0017
reviewed_commit: 06bf521
reviewer: codex-structured-review
status: passed
created_at: 2026-07-08
---

# Review TASK-0017

## Scope

HTML5/realtime слой игры Collabix: комнаты, join/create flow, live ActionCable канал, серверный snapshot состояния, таймер хода, голосование, финальная договорённость, moderator/reconnect элементы и durable outbox для game-room broadcasts.

Implementation commit: `06bf521`.

## Automated evidence

- `RAILS_ENV=test rtk bundle exec rspec` — 165 examples, 0 failures.
- `rtk bundle exec rubocop --cache false` — 176 files, no offenses.
- `rtk bundle exec brakeman` — новых application warnings нет; weak EOLRails warning для Rails 7.2.3 принят через TASK-0013.
- `rtk bundle exec vite build` — passed.
- `rtk ruby scripts/check_docs.rb --all` — passed.
- `rtk docker build -t collabix:task-0017 .` — passed.
- `rtk docker run --rm -e SECRET_KEY_BASE_DUMMY=1 collabix:task-0017 bin/rails runner "puts [GameRoomBroadcaster.name, OutboxEvent.name, OutboxEventProcessorJob.name, GameRoomChannel.name].join(' | ')"` — runtime smoke passed.
- Browser smoke через внешний Playwright against `http://127.0.0.1:3200` — create 2-participant room, open live room, verify network status, participants, state, leaderboard translation and UI copy. Evidence screenshots: `/private/tmp/collab-task-0017-game-lobby.png`, `/private/tmp/collab-task-0017-game-room.png`.

## Findings

- P2/P3: временный Playwright, установленный для ручного browser smoke, попал в `devDependencies`; production Dockerfile выполняет `npm ci` без omit-dev на build-stage, поэтому dependency могла раздувать image build. Исправлено перед закрытием: Playwright удалён из `package.json` и `package-lock.json`.
- P3: внешний browser smoke показал один несущественный `/favicon.ico` 404. Не блокирует TASK-0017; favicon/product polish можно вынести в отдельную UI-задачу.
- Ограничение: outbox в TASK-0017 покрывает только `game_room.broadcast`; расширение на Telegram, LLM metadata и task workflow оформлено отдельной TASK-0023.

Открытых P0, P1 и P2 нет.

## Verdict

Passed. TASK-0017 можно перевести в `ready-for-release`.
