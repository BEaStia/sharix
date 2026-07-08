---
id: TASK-0005
title: Close game-rules conformance gaps
status: ready-for-release
phase: publication
priority: P0
owner: project-team
created_at: 2026-07-01
started_at: 2026-07-08
finished_at: 2026-07-08
last_activity_at: 2026-07-08
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
article: ../../.articles/0005-game-rules-conformance.md
---

# TASK-0005: Close game-rules conformance gaps

## Goal

Доказать соответствие цифровой игры правилам Виктории Викторовой и закрыть частичные реализации.

## Scope

- Invariant tests: 40 карточек на каждом из четырёх уровней и 12 специальных клеток.
- Серверный deadline хода: пять минут, специальные лимиты две/семь минут.
- Полные workflows для neighbor, moderator choice, team collaboration, wildcard и swap.
- Ровно один голос за чужую идею в круге и корректный переход кругов.
- Зафиксировать продуктово-юридическое решение о подтверждении финальной договорённости и реализовать выбранный вариант; рекомендуемый вариант — раздельное подтверждение сторон.

## Dependencies

[TASK-0002](../ready-for-release/0002-stabilize-quality-baseline.md), [product brief](../../docs/source/product_brief.md).

## Acceptance criteria

Интеграционный сценарий проходит игру от join до финального соглашения; сервер отклоняет просроченный ход, повторный голос и одностороннюю «общую подпись».

## Verification

- Added red/green targeted coverage for game constants, seed invariants, vote chip accounting, turn deadlines and final agreement confirmations.
- State-transition matrix: `.quality/game-rules-state-transition-matrix.md`.
- Targeted run: `RAILS_ENV=test rtk bundle exec rspec spec/services/game_engine_service_spec.rb spec/requests/web_game_agreements_spec.rb spec/requests/api/v1/game_sessions_spec.rb` — 16 examples, 0 failures.
- Full RSpec: `RAILS_ENV=test rtk bundle exec rspec` — 179 examples, 0 failures.
- RuboCop: `rtk bundle exec rubocop --cache false` — 181 files, no offenses.
- Brakeman: only known weak EOLRails warning for Rails 7.2.3, tracked by TASK-0013.
- Vite build: `rtk bundle exec vite build` — passed/skipped as up-to-date; production Vite build also passed during Docker build.
- Docs audit: `rtk ruby scripts/check_docs.rb --all` — passed.
- Docker: `rtk docker build -t collabix:task-0005 .` — passed.
- Container smoke: `rtk docker run --rm -e SECRET_KEY_BASE_DUMMY=1 collabix:task-0005 bin/rails runner "puts [GameEngineService::SPECIAL_CELLS.size, GameEngineService::TIME_LIMITS[:default], Card::SPECIAL_TYPES.include?('team_collab')].join(' | ')"` — `12 | 300 | true`.
- Review remediation: scoped final agreement lookup to current room, added row lock/transaction for signing, prevented post-sign text mutation, converted invalid votes to `GameError`, exposed pending confirmations in web/API room state, restricted final proposals to room participants, and serialized voting completion via `GameSession#with_lock`.

## Review and risks

Review пройден в `.reviews/TASK-0005/review-001.md`.

Согласовать с автором игры цифровые трактовки автоматической фишки и специальных клеток. Текущая MVP-трактовка: фишка начисляется за каждый валидный голос, отдельного winner-бонуса при переходе раунда нет.

## Article

Статья создана: `.articles/0005-game-rules-conformance.md`.

## Handoff

Передать стабильный game API пользовательскому интерфейсу.
