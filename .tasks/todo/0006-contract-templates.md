---
id: TASK-0006
title: Implement agreement and contract templates
status: todo
phase: implementation
priority: P1
owner: project-team
created_at: 2026-07-01
started_at: null
finished_at: null
last_activity_at: 2026-07-01
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
article: ../../.articles/0006-contract-templates.md
---

# TASK-0006: Implement agreement and contract templates

## Goal

Превратить свободный `agreement_text` в управляемый договорный workflow.

## Scope

- Модели шаблона и версии шаблона.
- Поля сторон, предмета, вкладов, сроков, KPI, распределения дохода и выхода из коллаборации.
- Preview/render, фиксация версии и экспорт.
- Раздельные подтверждения сторон и история изменений.

## Dependencies

[TASK-0005](../ready-for-release/0005-game-rules-conformance.md); юридические тексты и способ подтверждения должны быть согласованы человеком.

## Acceptance criteria

Соглашение воспроизводимо из зафиксированной версии шаблона; изменение шаблона не меняет уже созданные документы; обе стороны подтверждают одну версию.

## Verification

Model/request/rendering specs и ручная юридическая проверка.

## Review and risks

Не представлять шаблон как юридическую консультацию. Зафиксировать disclaimer и хранение персональных данных.

## Article

Создать `.articles/0006-contract-templates.md` перед завершением.

## Handoff

Передать события подписания аналитике и будущему billing workflow.
