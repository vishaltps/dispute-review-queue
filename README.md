# Dispute Review Queue

A Rails 8 application for managing payment dispute workflows. Receives dispute events via webhooks, processes them through a state machine, and provides an admin UI for reviewing and resolving disputes.

## Tech Stack

- **Ruby 4.0.1 / Rails 8.1** — Application framework
- **PostgreSQL** — Primary database
- **Redis + Sidekiq** — Background job processing
- **AASM** — State machine for dispute lifecycle
- **Hotwire (Turbo + Stimulus)** — Frontend interactivity
- **Tailwind CSS** — Styling
- **Chartkick + Chart.js** — Reporting charts
- **Active Storage** — File uploads (local disk)
- **RSpec** — Test suite

## Setup

### Prerequisites

- Ruby 4.0.x
- PostgreSQL running locally
- Redis running locally (`brew services start redis`)

### Quick Start

```bash
bin/setup --skip-server
```

This will install dependencies, prepare the database, seed sample data, and set up Active Storage.

### Manual Setup

```bash
bundle install
bin/rails db:create db:migrate db:seed
```

### Running the Application

In separate terminals:

```bash
bin/rails server        # Web server on http://localhost:3000
bundle exec sidekiq     # Background job processor (required for webhook processing)
```

Or use `bin/dev` to start both together.

### Default Users

| Email | Password | Role |
|-------|----------|------|
| admin@example.com | password123 | admin |
| reviewer@example.com | password123 | reviewer |
| readonly@example.com | password123 | read_only |

Create additional users via rake:

```bash
rake users:create[user@example.com,password123,reviewer]
```

## Architecture

### Webhook Flow

```
External System → POST /webhooks/disputes (JSON)
                      ↓
                WebhookEvent (persisted, idempotent)
                      ↓
                ProcessDisputeEventJob (Sidekiq, critical queue)
                      ↓
                DisputeEventProcessor (service)
                      ↓
                Dispute (AASM state machine) + CaseAction (audit log)
```

### Dispute State Machine

```
open → needs_evidence → awaiting_decision → won
                                           → lost

won/lost → open (reopen with justification)
```

### RBAC Roles

| Role | View Queue | Manage Disputes | Attach Evidence | Admin |
|------|-----------|----------------|----------------|-------|
| admin | Yes | Yes | Yes | Yes |
| reviewer | Yes | Yes | Yes | No |
| read_only | Yes | No | No | No |

## Key Design Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Money storage | Integer cents (`amount_cents`) | No floating point errors |
| Idempotency | WebhookEvent table with `external_id` + `event_type` unique constraint | Auditable, database-backed, no Redis dependency |
| Out-of-order handling | Compare `occurred_at` against `updated_at`, skip stale events | Simple timestamp-based ordering |
| State machine | AASM gem | Industry standard, clean DSL, built-in guards |
| Auth | Rails 8 built-in generator | Zero additional dependencies, session-based |
| Frontend | Hotwire (Turbo + Stimulus) | Rails 8 default, no build step |
| Charts | Chartkick + Chart.js | One-liner view helpers, minimal code |
| File uploads | Active Storage (local disk) | Built-in, no cloud dependencies |

## Webhook API

### POST /webhooks/disputes

Accepts JSON payloads for dispute lifecycle events. No authentication required.

**Required fields:** `event_id`, `event_type`, `dispute_external_id`, `charge_external_id`, `amount`, `currency`, `status`, `occurred_at`

**Event types:** `dispute.opened`, `dispute.updated`, `dispute.closed`

**Responses:**
- `200 { "status": "accepted" }` — New event accepted and enqueued
- `200 { "status": "duplicate" }` — Duplicate event (idempotent)
- `422 { "status": "error" }` — Missing required fields

### Sample Webhook Scripts

```bash
# Single event
./scripts/post_webhook.sh

# Full lifecycle (opened → updated → closed)
ruby scripts/send_sample_events.rb
```

## Reports

- **Daily Dispute Volume** (`/reports/daily_volume`) — Bar chart + table of disputes opened per day with total amounts. Supports date range filtering and JSON API.
- **Time to Decision** (`/reports/time_to_decision`) — Line chart of p50/p90 resolution times (hours) grouped by week. JSON API available.

## Running Tests

```bash
bundle exec rspec
```

## Rake Tasks

```bash
rake users:create[email,password,role]  # Create a single user
rake users:seed                          # Create default dev users
rake charges:generate[count]             # Generate sample charges
rake db:seed                             # Seed users + sample disputes
```
