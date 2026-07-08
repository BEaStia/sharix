---
id: RISK-0003
category: architecture
status: open
likelihood: medium
impact: high
owner: project-team
review_at: 2026-08-08
---

# Outbox payload and delivery drift

## Statement

Outbox снижает риск потери side effects, но создаёт новый риск: разные event type могут начать хранить лишние персональные данные, секреты, LLM prompt/response content или неидемпотентные payload-ы. При расширении на Telegram и task workflow это может привести к дублям сообщений, утечке данных и сложной ручной очистке failed events.

## Mitigation

- Для каждого `event_type` фиксировать минимальный payload contract.
- Не хранить секреты, токены, LLM prompt/response content и лишние контакты.
- Добавлять idempotency/deduplication перед расширением на Telegram.
- Мониторить `outbox_events.status`, `attempts_count`, `available_at`.

## Trigger

Новый `event_type`, рост failed/pending events, появление персональных данных в payload без явного решения, повторная доставка одного Telegram/task side effect.

## Links

- ADR-0003: `.decisions/0003-outbox-for-reliable-side-effects.md`
- TASK-0017: `.tasks/in-progress/0017-html5-game-with-websockets.md`
- TASK-0023: `.tasks/todo/0023-expand-outbox-side-effects.md`
