# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

The repository workflow is defined in `AGENTS.md`. Before changing code, read `.handoff/current-state.md`, the single task in `.tasks/in-progress/`, and its linked ADR and risks. Keep those artifacts synchronized after the work session.

## Project Overview

Collabix — API-only Rails 7.2 приложение для поиска и организации бизнес-партнёрств через геймификацию. Язык интерфейса — русский, часовой пояс — Moscow.

## Common Commands

```bash
# Setup
bin/setup                          # Initial project setup (bundle, db:prepare)

# Server
bin/rails server                   # Start on port 3000

# Tests
bundle exec rspec                  # Run all tests
bundle exec rspec spec/scripts/check_docs_spec.rb # Test second-brain invariants
bundle exec rspec spec/models/     # Run model specs
bundle exec rspec spec/requests/   # Run request specs
bundle exec rspec spec/services/   # Run service specs
bundle exec rspec spec/path_spec.rb:42  # Run single test by line

# Lint
bin/rubocop                        # Rubocop (inherits rubocop-rails-omakase)
bin/rubocop -a                     # Autocorrect
bin/brakeman                       # Security scan
ruby scripts/check_docs.rb --all   # Audit task workflow and Markdown links

# Database
bin/rails db:prepare               # Create + migrate + seed (idempotent)
bin/rails db:migrate               # Run pending migrations
bin/rails db:seed                  # Seed data (admin user, cards, niches, etc.)

# Swagger docs
RAILS_ENV=test bundle exec rspec spec/requests/ --format Rswag::Specs::SwaggerFormatter
```

## Architecture

### Key Patterns

- **Service Objects**: All business logic lives in `app/services/`. Base class `ApplicationService` provides `.call(...)` class method pattern. Always use `ServiceName.call(args)`.
- **AASM State Machines**: `GameSession` (waiting → active → voting → finished) and `Collaboration` (draft → proposed → negotiating → agreed → completed/rejected) use AASM for state management with guards and callbacks.
- **UUID Primary Keys**: All models use UUID as primary key (configured in `config/application.rb`).
- **JWT Authentication**: API endpoints protected via `authenticate_partner!` in `Api::V1::BaseController`. Token contains `partner_id` and 24h expiration.

### Core Domain

- **Partner** — authenticated user/business (Devise + JWT)
- **GameSession** — game board with 40 cells across 4 levels, 2-20 players, dice rolls, card draws, collaboration pitches, voting
- **Collaboration** — partnership proposal between partners, goes through state machine, has ROI calculation and voting
- **Card** — game cards (regular by level + 12 special types: swap_card, double_chips, challenge, etc.)
- **Quest** — tasks assigned to partners (collaboration, networking, unconventional types)
- **Niche** — hierarchical business niches (self-referential parent_id)

### Services

| Service | Purpose |
|---------|---------|
| `CompatibilityCalculatorService` | Weighted score: niche(0.3) + geo(0.2) + KPI(0.2) + services(0.3) |
| `RoiCalculatorService` | ROI% with synergy multipliers based on compatibility |
| `PartnerMatcherService` | Finds best matches using compatibility + ROI |
| `GameEngineService` | Game board orchestration: dice, cards, turns, voting |
| `QuestGeneratorService` | Dynamic quest generation by type |
| `TelegramBotService` | Bot with 10-step partner verification workflow |

### API Structure

All endpoints under `/api/v1/`. Key namespaces:
- `partners/` — CRUD, search, matches, KPIs
- `game/sessions/` — game lifecycle (create, join, start, roll, vote, sign)
- `collaborations/` — lifecycle (propose, accept, reject), ROI
- `quests/` — list, start, complete
- `calculator/` — compatibility, ROI, partner_score
- `telegram/webhook` — Telegram bot webhook

### Background Jobs

Sidekiq processes async work: ROI calculation, match caching, quest cleanup, game round processing, Telegram notifications, weekly stats. Redis required.

### Admin Panel

ActiveAdmin at `/admin/` for managing partners, niches, game sessions, cards, quests. Sidekiq Web UI at `/sidekiq/` (basic auth).

## Testing

- **Framework**: RSpec + FactoryBot + Shoulda Matchers + DatabaseCleaner (transactional)
- **Structure**: `spec/models/`, `spec/requests/api/v1/`, `spec/services/`, `spec/factories/`
- **Auth in tests**: Use `auth_headers(partner)` helper from `spec/support/request_helpers.rb` for authenticated requests
- **Factories**: Key traits — `:with_kpi`, `:complete`, `:city_level`, `:with_telegram`

## Infrastructure

- **DB**: PostgreSQL (dev/test port: 5433, user: postgres)
- **Redis**: Required for Sidekiq and caching (TelegramBotService uses 30-min TTL)
- **Deploy**: Docker multi-stage build + docker-compose (app, db, redis, sidekiq, nginx, certbot). Makefile in `deploy/` for common ops.
- **CI**: GitHub Actions — Brakeman scan + Rubocop lint on PRs and pushes to main
