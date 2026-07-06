# ADR-0002: Optional OpenAI-compatible ideation boundary

- Date: 2026-07-06
- Status: accepted

## Context

Collabix нужен вариативный текст для квестов и игровой комнаты, но расчёты совместимости, ROI, верификация и переходы игры уже определены детерминированными правилами. Прямая зависимость домена от одного LLM-провайдера увеличила бы стоимость переключения и риск утечки данных.

## Options

1. Встроить SDK конкретного провайдера прямо в `QuestGeneratorService`.
2. Использовать OpenAI-compatible HTTP adapter за локальным сервисным контрактом.
3. Не подключать LLM и оставить только статические шаблоны.

## Decision

Используем вариант 2 как opt-in experiment. `LlmIdeationService` отвечает за consent, минимизацию контекста, schema validation, fallback и observability; `Llm::OpenAiCompatibleProvider` — только за transport. Доменный код получает обычный Hash и всегда сохраняет детерминированный fallback.

Во внешний provider не отправляются название компании, контакты, Telegram username, ИНН и свободное описание. Разрешены ниша, география, уровень, curated card/quest text. Output не участвует в ROI, verification, moderation, payments или переходах state machine.

## Consequences

- Provider можно заменить без изменения квестов и game-room endpoint.
- Без consent, endpoint или API key продукт работает как раньше.
- Token budget ограничен 100–800, timeout — 1–15 секунд, дневной лимит — 1–500 запросов на партнёра.
- Качество остаётся экспериментальным и требует повторной оценки на пилоте; offline dataset проверяет контракт, но не заменяет пользовательские метрики.

## Links

[TASK-0011](../.tasks/ready-for-release/0011-llm-assisted-ideation.md), [RISK-0002](../.risks/0002-llm-quality-cost-and-data.md), [LLM policy](../docs/LLM_IDEATION.md).
