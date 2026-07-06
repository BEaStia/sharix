---
id: RISK-0002
category: product-and-data
status: mitigated
likelihood: medium
impact: medium
owner: project-team
review_at: 2026-08-15
---

# LLM quality, cost and data exposure

## Statement

Вариативные подсказки могут быть бесполезными, небезопасными или дорогими; передача лишнего контекста создаёт риск раскрытия данных компании.

## Mitigation

Функция выключена без явного consent и provider credentials. Prompt исключает прямые идентификаторы и свободное описание, output проходит строгую схему и unsafe-term guard, timeout и max tokens ограничены, любой сбой возвращает детерминированный текст. Метаданные вызова отправляются через `ActiveSupport::Notifications` без prompt и response body.

## Trigger

Пересмотреть риск при смене provider/data policy, появлении хранения prompt/response, превышении бюджета или по результатам пилота TASK-0010.

## Links

[ADR-0002](../.decisions/0002-optional-llm-ideation-boundary.md), [TASK-0011](../.tasks/in-progress/0011-llm-assisted-ideation.md).
