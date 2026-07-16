# Optional LLM ideation

LLM в Sharix дополняет, но не заменяет правила продукта. Он формирует collaboration hint, 2–4 conversation starters, три шаблона гипотез, 1–3 moderator hints и краткое объяснение матча. Тот же контракт доступен участнику игровой комнаты через `POST /game/:id/assistant_hint`.

## Включение

Нужны одновременно:

- сохранённый consent пользователя `llm_consent_at`;
- `SHARIX_LLM_ENDPOINT`;
- `SHARIX_LLM_API_KEY`.

Дополнительные настройки: `SHARIX_LLM_MODEL`, `SHARIX_LLM_PATH`, `SHARIX_LLM_TIMEOUT_SECONDS`, `SHARIX_LLM_MAX_TOKENS`, `SHARIX_LLM_DAILY_REQUEST_LIMIT`, `SHARIX_LLM_TEMPERATURE`. Timeout ограничивается диапазоном 1–180 секунд, output budget — 100–2000 токенов, дневной лимит — 1–500 запросов на партнёра, temperature — 0–1.

Для OpenRouter можно использовать алиасы:

```bash
LLM_PROVIDER=openrouter
OPENROUTER_API_KEY=your_openrouter_api_key
OPENROUTER_MODEL=qwen/qwen3.7-plus
SHARIX_LLM_TIMEOUT_SECONDS=120
SHARIX_LLM_MAX_TOKENS=1200
```

В этом режиме endpoint берётся как `https://openrouter.ai/api/v1`, path остаётся `chat/completions`. Дополнительно можно задать `OPENROUTER_SITE_URL` и `OPENROUTER_APP_NAME`; если они не заданы, используются `PUBLIC_APP_URL` и `Sharix`.

## Data policy

Отправляются только ниша, география, уровень и curated text карточки/квеста. Не отправляются название компании, email, телефон, Telegram username, ИНН и свободное описание. Prompt не пишется в лог. При provider error пишется только ограниченный sanitized summary ответа: HTTP status, shape, finish reason, content length и короткий excerpt без API key; `llm_usage_events` содержат status, budget, provider class, model и quest type.

## Fallback и ограничения

Invalid JSON, schema mismatch, unsafe output, timeout и provider error дают пустой assistant payload. `QuestGeneratorService` и game-room endpoint после этого возвращают существующие детерминированные подсказки. LLM не вычисляет ROI и не меняет verification, moderation, payments или game state.

## Offline eval

`ruby scripts/evaluate_llm_ideation.rb` сравнивает три curated candidate cases со статическим baseline по полноте, actionability, specificity, variety и safety. Это regression harness, а не доказательство пользовательской ценности; решение о расширении принимает пилот TASK-0010.
