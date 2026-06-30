# Локальный Kanban

Поток: `todo -> in-progress -> ready-for-release`, либо `in-progress -> cancelled`. Единица ценности — один task-файл. Начало — перенос в `in-progress`; завершение — выполненный DoD и перенос в `ready-for-release`.

WIP-лимит равен 1. Следующую задачу берём только при свободной ёмкости: сначала `P0/P1`, затем разблокировка и порядок зависимостей. Внутренняя `phase`: `implementation`, `verification`, `review`, `remediation`, `publication`.

Блокировка остаётся в `in-progress` и обязана иметь `blocked_reason`, `blocked_since`, `unblock_action`. После каждой третьей завершённой задачи workflow пересматривается по WIP, throughput, age и cycle time.

В `ready-for-release` задача попадает только с актуальным review SHA, статьёй по [`.articles/STYLEGUIDE.md`](../.articles/STYLEGUIDE.md), трассировкой, обновлённым handoff и пройденным [Definition of Done](../.quality/definition-of-done.md).
