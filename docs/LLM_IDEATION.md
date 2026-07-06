# Optional LLM ideation

LLM в Collabix дополняет, но не заменяет правила продукта. Он формирует collaboration hint, 2–4 conversation starters, три шаблона гипотез, 1–3 moderator hints и краткое объяснение матча. Тот же контракт доступен участнику игровой комнаты через `POST /game/:id/assistant_hint`.

## Включение

Нужны одновременно:

- сохранённый consent пользователя `llm_consent_at`;
- `COLLABIX_LLM_ENDPOINT`;
- `COLLABIX_LLM_API_KEY`.

Дополнительные настройки: `COLLABIX_LLM_MODEL`, `COLLABIX_LLM_PATH`, `COLLABIX_LLM_TIMEOUT_SECONDS`, `COLLABIX_LLM_MAX_TOKENS`, `COLLABIX_LLM_DAILY_REQUEST_LIMIT`, `COLLABIX_LLM_TEMPERATURE`. Timeout ограничивается диапазоном 1–15 секунд, output budget — 100–800 токенов, дневной лимит — 1–500 запросов на партнёра, temperature — 0–1.

## Data policy

Отправляются только ниша, география, уровень и curated text карточки/квеста. Не отправляются название компании, email, телефон, Telegram username, ИНН и свободное описание. Prompt и response body не пишутся в лог; событие `llm.ideation.collabix` и `llm_usage_events` содержат только status, budget, provider class, model и quest type.

## Fallback и ограничения

Invalid JSON, schema mismatch, unsafe output, timeout и provider error дают пустой assistant payload. `QuestGeneratorService` и game-room endpoint после этого возвращают существующие детерминированные подсказки. LLM не вычисляет ROI и не меняет verification, moderation, payments или game state.

## Offline eval

`ruby scripts/evaluate_llm_ideation.rb` сравнивает три curated candidate cases со статическим baseline по полноте, actionability, specificity, variety и safety. Это regression harness, а не доказательство пользовательской ценности; решение о расширении принимает пилот TASK-0010.
