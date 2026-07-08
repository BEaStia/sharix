# TASK-0005: матрица переходов игровой машины состояний

- Updated: 2026-07-08
- Scope: цифровая механика «Коллабикс» из `docs/source/product_brief.md`, раздел 6.

| Состояние | Действие | Ожидаемый переход | Проверка |
|---|---|---|---|
| `waiting` | Модератор стартует игру при 2+ участниках | `active`, `current_round = 1`, первый ход активирован | `spec/requests/web_games_spec.rb`, existing room flow |
| `active` | Текущий игрок бросает кубик в пределах дедлайна | позиция обновлена, карточка/спецзадание выбраны по клетке | `spec/services/game_engine_service_spec.rb` |
| `active` | Текущий игрок действует после дедлайна | действие отклонено ошибкой `Время хода истекло` | `spec/services/game_engine_service_spec.rb` |
| `active` | Обычный ход | лимит 5 минут | `spec/services/game_engine_service_spec.rb` |
| `active` + `challenge` | Быстрый вызов | лимит 2 минуты | `spec/services/game_engine_service_spec.rb` |
| `active` + `team_collab` | Командная коллаборация | лимит 7 минут | `spec/services/game_engine_service_spec.rb` |
| `active` | Последний игрок круга завершает ход | `voting`, `current_turn_started_at = nil` | `GameSession#advance_turn`, covered by request/service round specs |
| `voting` | Игрок голосует за чужую идею | ровно один голос за раунд; автор идеи получает 1 фишку | `spec/services/game_engine_service_spec.rb` |
| `voting` | Игрок пытается голосовать повторно или за себя | действие отклонено модельными validations | `spec/models/collaboration_vote_spec.rb` |
| `voting` | Все участники проголосовали, раунды остались | `active`, следующий раунд, первый участник получает ход | `spec/services/game_engine_service_spec.rb`, `spec/requests/web_games_spec.rb` |
| `voting` | Все участники проголосовали на последнем раунде | `finished` + `is_final_round = true` | `GameEngineService#next_round!`; full final scenario remains in TASK-0005 DoD scope |
| `finished` + final | Участник предлагает финальную коллаборацию другому участнику | создаётся final collaboration с ROI estimate | `spec/services/game_engine_service_spec.rb`, `spec/requests/web_games_spec.rb` |
| `finished` + final | Одна сторона подтверждает договорённость | confirmation сохранён, `agreement_signed = false`, бонусы не начислены | `spec/services/game_engine_service_spec.rb`, `spec/requests/web_game_agreements_spec.rb` |
| `finished` + final | Вторая сторона подтверждает договорённость | `agreement_signed = true`, обе стороны получают по 2 фишки | `spec/services/game_engine_service_spec.rb`, `spec/requests/web_game_agreements_spec.rb` |

## Инварианты поля и карточек

| Инвариант | Проверка |
|---|---|
| 40 обычных карточек на каждом уровне: `local`, `city`, `federal`, `global` | `spec/models/card_seed_invariant_spec.rb` |
| 12 специальных клеток на поле 1–40 | `spec/services/game_engine_service_spec.rb` |
| 12 seeded special cards для специальных клеток; типы могут повторяться, как на поле (`swap_card`, `double_chips`) | `spec/models/card_seed_invariant_spec.rb` |

## Зафиксированные трактовки MVP

- Фишка за голос начисляется автору выбранной идеи сразу при валидном голосе; отдельного winner-бонуса при переходе раунда нет.
- Финальная договорённость считается подписанной только после подтверждения обеих сторон.
- Legacy-флаг `agreement_signed` сохраняется для API/UI совместимости, но теперь означает полное двустороннее подтверждение.
