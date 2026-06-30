---
id: RISK-0001
category: delivery
status: open
likelihood: high
impact: high
owner: project-team
review_at: 2026-07-01
---

# Unversioned project baseline

## Statement

В `main` нет commit, а весь проект не отслеживается Git. Нельзя доказательно отделить исходный scaffold от новых изменений или привязать review к неизменному снимку.

## Mitigation

Проверить текущий baseline, создать первый commit, затем проводить review и последующие изменения отдельными task-scoped commit.

## Trigger

Любая попытка перевести [TASK-0001](../.tasks/in-progress/0001-second-brain-bootstrap.md) в `ready-for-release` до появления commit SHA.

## Links

[ADR-0001](../.decisions/0001-second-brain-workflow.md), [handoff](../.handoff/current-state.md).
