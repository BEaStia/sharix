# Technology Radar — 2026-06-30

| Ring | Item | Rationale | Review trigger |
|---|---|---|---|
| adopt | Ruby on Rails 7.2 API | Текущая основа приложения и API | major framework upgrade |
| adopt | RSpec | Существующий тестовый стек | изменение test framework |
| adopt | PostgreSQL + Redis + Sidekiq | Существующая persistence и background jobs архитектура | смена runtime topology |
| adopt | Markdown docs-as-code | Единый локальный источник истины по ADR-0001 | каждая третья завершённая задача |
| trial | pre-commit docs audit | Проверяем workflow до push | после трёх задач |
| assess | codebase-memory graph | Ускоряет межсессионное исследование кода | после первого крупного feature task |
| caution | Unreviewed generated baseline | В `main` нет commit и доказуемой истории | после baseline review |
