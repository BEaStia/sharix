---
id: RISK-0001
category: delivery
status: closed
likelihood: low
impact: high
owner: project-team
review_at: 2026-07-01
---

# Unversioned project baseline

## Statement

Изначально в `main` не было commit, поэтому нельзя было доказательно отделить scaffold от новых изменений или привязать review к снимку.

## Mitigation

Проверить текущий baseline, создать первый commit, затем проводить review и последующие изменения отдельными task-scoped commit.

## Trigger

Риск был закрыт после baseline commit `c8238a09eb8c3a236ce46afacfc042c813d82612` и review [TASK-0001](../.tasks/ready-for-release/0001-second-brain-bootstrap.md).

## Resolution

Последующие изменения оформляются task-scoped commit; TASK-0001 reviewed на `7f7e4ea573cd95e19c6626eaac362ea841ab7f31`.

## Links

[ADR-0001](../.decisions/0001-second-brain-workflow.md), [handoff](../.handoff/current-state.md).
