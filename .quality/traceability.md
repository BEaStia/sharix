# Матрица трассировки

| Requirement | Source | Task | Verification | ADR | Review | Article |
|---|---|---|---|---|---|---|
| Переносимый контекст разработки | legal-raggy workflow | TASK-0001 | `spec/scripts/check_docs_spec.rb` + full audit | ADR-0001 | REVIEW-0001-001 | `.articles/0001-second-brain-bootstrap.md` |
| Воспроизводимый quality baseline | TASK-0001 verification | TASK-0002 | full RSpec + RuboCop + Brakeman + container smoke | not required | REVIEW-0002-001 | `.articles/0002-stabilize-quality-baseline.md` |
| Поиск по нише, гео, бюджету, KPI и ценам | Product brief 3–4 | TASK-0003 | request/service specs + OpenAPI | pending | pending | `.articles/0003-complete-partner-discovery.md` |
| Верификация и защита от злоупотреблений | Product brief 5, 8 | TASK-0004 | model/request/admin specs | pending | pending | `.articles/0004-verification-and-moderation.md` |
| Полное соответствие механике игры | Product brief 6 | TASK-0005 | `spec/services/game_engine_service_spec.rb`, `spec/models/card_seed_invariant_spec.rb`, `spec/models/collaboration_vote_spec.rb`, `spec/requests/web_game_agreements_spec.rb`, `.quality/game-rules-state-transition-matrix.md` | pending | pending | `.articles/0005-game-rules-conformance.md` |
| Шаблоны договоров и две стороны соглашения | Product brief 6, 9 | TASK-0006 | model/request/render specs | pending | pending | `.articles/0006-contract-templates.md` |
| Пользовательский web MVP | Product brief 4 | TASK-0007 | e2e + responsive QA | pending | pending | `.articles/0007-web-mvp.md` |
| Чат, советы и обратная связь | Product brief 1, 6 | TASK-0008 | auth/request/job specs | pending | pending | `.articles/0008-chat-and-feedback.md` |
| Подписки и комиссия | Product brief 9 | TASK-0009 | provider sandbox + reconciliation | pending | pending | `.articles/0009-monetization.md` |
| Пилот на 200+ пользователях | Product brief 9 | TASK-0010 | event contracts + pilot report | pending | pending | `.articles/0010-product-analytics-pilot.md` |
| Вариативная AI-поддержка идей | Product brief 10, optional | TASK-0011 | fallback/schema/consent specs + offline eval | ADR-0002 | REVIEW-0011-001 | `.articles/0011-llm-assisted-ideation.md` |
| Решение no-code против Rails | Product brief 10 | TASK-0012 | architecture review + ADR | pending | pending | `.articles/0012-resolve-no-code-architecture.md` |
| Поддерживаемая Rails release line | Brakeman EOLRails | TASK-0013 | RSpec + Brakeman + smoke | pending | pending | `.articles/0013-upgrade-rails-support-line.md` |
