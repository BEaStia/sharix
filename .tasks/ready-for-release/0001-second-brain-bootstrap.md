---
id: TASK-0001
title: Repository-local second brain
status: ready-for-release
phase: publication
priority: P0
owner: project-team
created_at: 2026-06-30
started_at: 2026-06-30
finished_at: 2026-07-01
last_activity_at: 2026-07-01
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
article: ../../.articles/0001-second-brain-bootstrap.md
---

# TASK-0001: Repository-local second brain

## Goal

Перенести в Collabix проверяемый repository-local workflow из legal-raggy, адаптировав команды и аудит к Ruby/Rails.

## Scope

Kanban, ADR, handoff, reviews, risks, quality gates, traceability, technology radar, article workflow, Ruby docs auditor, pre-commit, CI, канонический product brief и проверяемый backlog пробелов.

## Dependencies

Следует [ADR-0001](../../.decisions/0001-second-brain-workflow.md).

## Small steps

1. Создать структуру памяти и шаблоны.
2. Добавить Ruby-аудитор и тесты.
3. Подключить audit к pre-commit/pre-push и CI.
4. Выполнить проверки и review текущего SHA.
5. Импортировать исходное продуктовое задание, сверить его с кодом и разложить пробелы в todo-задачи.

## Acceptance criteria

- Новый исполнитель находит активную задачу и точное следующее действие без истории чата.
- Аудитор обнаруживает дубли task ID, неверный статус, WIP > 1, некорректную фазу, блокировку без действия и битые Markdown-ссылки.
- Локальные hooks и CI запускают один и тот же полный audit.
- Требования из сообщений заказчика сохранены в [`docs/source/product_brief.md`](../../docs/source/product_brief.md), а статусы подтверждены в [`docs/PRODUCT_REQUIREMENTS_AUDIT.md`](../../docs/PRODUCT_REQUIREMENTS_AUDIT.md).

## Verification

`ruby scripts/check_docs.rb --all` — passed; `bundle exec rspec spec/scripts/check_docs_spec.rb` — 6 examples, 0 failures.

## Review and risks

[REVIEW-0001-001](../../.reviews/TASK-0001/review-001.md) проверил commit `7f7e4ea573cd95e19c6626eaac362ea841ab7f31`; открытых P0–P3 нет.

## Article

[`.articles/0001-second-brain-bootstrap.md`](../../.articles/0001-second-brain-bootstrap.md).

## Handoff

TASK-0002 стабилизирует Rails test/lint baseline до feature-разработки.
