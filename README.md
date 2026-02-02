# Dispute Review Queue

A Rails 8 application implementing a miniature dispute management flow for payment-like records. Ingests webhook events for disputes on charges, maintains a review queue with a state machine and audit trail, provides an admin UI to triage and transition disputes, and produces two reporting pages exercising money math and time-zone boundaries.

## Screenshots

### Dashboard
![Dashboard](docs/screenshots/dashboard.png)

### Dispute Queue
![Dispute Queue](docs/screenshots/dispute-queue.png)

### Dispute Detail
![Dispute Detail](docs/screenshots/dispute-detail.png)

### Reports — Daily Volume
![Daily Volume Report](docs/screenshots/report-daily-volume.png)

### Reports — Time to Decision
![Time to Decision Report](docs/screenshots/report-time-to-decision.png)

## Tech Stack

| Component | Choice | Why |
|-----------|--------|-----|
| Ruby 4.0.1 / Rails 8.1 | Application framework | Latest stable Rails with built-in auth generator |
| PostgreSQL | Primary database | JSONB support for payloads, strong constraint enforcement |
| Redis + Sidekiq (OSS) | Background jobs | Reliable webhook processing with retries |
| AASM | State machine | Industry standard, clean DSL, transition guards and callbacks |
| Hotwire (Turbo + Stimulus) | Frontend | Rails 8 default, no build step, server-rendered with sprinkles of interactivity |
| Tailwind CSS | Styling | Utility-first, ships with Rails 8, rapid UI development |
| Chartkick + Chart.js | Charts | One-liner view helpers for bar/line charts |
| Active Storage (local disk) | File uploads | Built-in, no cloud dependencies |
| RSpec | Testing | Expressive syntax, factory-based test data |

All dependencies are local. No cloud accounts, no paid services, no external signups required.

## Getting Started

### Prerequisites

- Ruby 4.0.x (install via rbenv or asdf)
- PostgreSQL running locally (`brew services start postgresql`)
- Redis running locally (`brew services start redis`)

### 1. Bootstrap the application

```bash
bin/setup --skip-server
```

This runs: bundle install → Redis check → DB create + migrate + seed → Active Storage setup → cleanup.

Or manually:

```bash
bundle install
bin/rails db:create db:migrate db:seed
```

### 2. Start the Rails server and Sidekiq

In separate terminals:

```bash
bin/rails server        # Web server on http://localhost:3000
bundle exec sidekiq     # Background job processor (processes webhook events)
```

Or start both together with:

```bash
bin/dev
```

### 3. Send sample webhook events

```bash
# Single dispute.opened event
./scripts/post_webhook.sh

# Full lifecycle: opened → needs_evidence → awaiting_decision → won/lost
ruby scripts/send_sample_events.rb
```

### 4. Populate sample charges (optional)

```bash
rake charges:generate[20]
```

### 5. Sign in

Visit http://localhost:3000 and sign in with one of the default users:

| Email | Password | Role |
|-------|----------|------|
| admin@example.com | password123 | admin |
| reviewer@example.com | password123 | reviewer |
| readonly@example.com | password123 | read_only |

Create additional users:

```bash
rake users:create[user@example.com,password123,reviewer]
```

## Architecture & Data Flow

### Webhook Ingestion Flow

```
External System (curl/script)
        ↓
POST /webhooks/disputes (JSON payload)
        ↓
Webhooks::DisputesController (thin — validates, persists, enqueues)
        ↓
WebhookEvent record (JSONB payload stored for traceability)
        ↓
ProcessDisputeEventJob (Sidekiq, critical queue, 5 retries)
        ↓
DisputeEventProcessor (service object — business logic)
        ↓
Dispute (AASM state transitions) + CaseAction (audit log)
```

The controller inherits from `ActionController::API` (no session/auth) and is deliberately thin — it validates the payload schema, creates a `WebhookEvent` record, and enqueues a Sidekiq job. All business logic lives in the `DisputeEventProcessor` service.

### Dispute State Machine

```
open → needs_evidence → awaiting_decision → won
                                           → lost

won/lost → open (reopen — requires justification note)
```

**State invariants:**
- A dispute always starts as `open` when created via `dispute.opened` webhook.
- Evidence is requested before a decision is made (`open → needs_evidence`).
- Evidence must be submitted before awaiting a decision (`needs_evidence → awaiting_decision`).
- Terminal states (`won`/`lost`) set `closed_at` automatically via AASM callbacks.
- Reopening clears `closed_at` and returns the dispute to `open` for re-evaluation.
- Webhooks can force-walk through intermediate states when a `dispute.closed` event arrives for a dispute that hasn't reached `awaiting_decision` yet — this handles real-world scenarios where intermediate status updates may be skipped.

**Rationale:** We chose a linear progression with reopen rather than allowing arbitrary transitions. This keeps the audit trail meaningful — every transition tells you something about the dispute's journey. The reopen path requires a justification note to maintain accountability.

### Admin UI

- **Dashboard** (`/`) — Summary cards (total, active, resolved), status breakdown, recent disputes.
- **Dispute Queue** (`/disputes`) — Filterable table with status pills, amounts, timestamps, time in state.
- **Case Detail** (`/disputes/:id`) — Full dispute info, role-gated state transition buttons, evidence list with file downloads, audit trail timeline.
- **Evidence Attachment** (`/disputes/:id/evidences/new`) — Form supporting text notes (stored in metadata JSONB) and file uploads (Active Storage). Creates an audit trail entry on submission.

## Authentication & RBAC

Authentication uses the **Rails 8 built-in generator** — session-based with `has_secure_password`, signed cookies, and a `Current` context object. No additional auth gems needed.

Authorization uses a custom `Authorization` concern with `require_role`, `require_manage_disputes`, and `require_admin` helpers. Unauthorized access raises `NotAuthorizedError` which redirects with a flash message.

| Capability | admin | reviewer | read_only |
|-----------|-------|----------|-----------|
| View dashboard, queue, case details | Yes | Yes | Yes |
| View reports | Yes | Yes | Yes |
| Transition dispute states | Yes | Yes | No |
| Attach evidence | Yes | Yes | No |
| Reopen disputes | Yes | Yes | No |
| User management | Yes | No | No |

The webhook endpoint (`POST /webhooks/disputes`) is exempt from authentication — it inherits from `ActionController::API` rather than `ApplicationController`.

## Idempotency & Out-of-Order Handling

### Strategy

**Uniqueness key:** `(external_id, event_type)` on the `webhook_events` table, enforced by a unique database index.

**Duplicate detection:** The controller uses `find_or_initialize_by(external_id:, event_type:)`. If the record already exists (`.persisted?`), it returns `200 { "status": "duplicate" }` without enqueuing a job. This means the same event delivered multiple times is safe.

**Job-level idempotency:** The `ProcessDisputeEventJob` checks `webhook_event.status == "processed"` before executing. If the event was already processed (e.g., a retry after the job succeeded but the ACK was lost), it short-circuits.

### Out-of-Order Updates

**Strategy:** Timestamp-based ordering. The `DisputeEventProcessor` compares the event's `occurred_at` against the dispute's `updated_at`. If the event is older than the last update, it's marked as `"skipped"`.

**Tradeoffs:**
- **Chosen approach (timestamp comparison):** Simple, no external dependencies, works well for most cases. The downside is that it relies on the external system providing accurate `occurred_at` timestamps. If two events have identical timestamps, the first one processed wins.
- **Alternative (sequence numbers):** Would provide stronger ordering guarantees but requires the external system to provide monotonically increasing sequence IDs, which we can't assume.
- **Alternative (event sourcing):** Would allow replaying events in correct order but adds significant complexity for this scope. We chose simplicity.

## Evidence Handling

Evidence is attached to disputes via a nested resource (`/disputes/:id/evidences`). Two kinds are supported:

- **Text notes** (`kind: "text_note"`) — Content stored in `metadata` JSONB field as `{ "content": "..." }`. Displayed inline on the case detail page.
- **File uploads** (`kind: "file_upload"`) — Files stored via Active Storage on local disk. Displayed as download links with filename and file size.

Evidence creation is restricted to `admin` and `reviewer` roles. Each attachment creates a `CaseAction` audit entry recording who added what.

## Reporting

### Daily Dispute Volume (`/reports/daily_volume`)

- Table showing date, count of disputes opened, and total disputed amount per day.
- Chartkick bar chart for visual representation.
- Date range filtering via `?from=YYYY-MM-DD&to=YYYY-MM-DD` (defaults to last 30 days).
- JSON API: `GET /reports/daily_volume.json` returns `[{ date, count, total_cents }]`.
- Timezone-aware grouping via the Groupdate gem using the current user's `time_zone`.

### Time-to-Decision (`/reports/time_to_decision`)

- Distribution of time from `opened_at` to `closed_at`, showing p50 and p90 percentiles.
- Grouped by week of closure.
- Chartkick line chart with two series (p50 in indigo, p90 in red).
- Only includes disputes with both `opened_at` and `closed_at` set.
- JSON API: `GET /reports/time_to_decision.json` returns `[{ week, count, p50, p90 }]`.
- Configurable lookback via `?weeks=N` (defaults to 12 weeks).

### Time Handling

All timestamps are stored in UTC in the database. Conversion happens at display and grouping boundaries:

- Each user has a `time_zone` column (default: `"America/New_York"`).
- `ApplicationController` sets `Time.zone` from `Current.user.time_zone` on every request via `before_action`.
- Reports pass the user's timezone to Groupdate's `group_by_day` and `group_by_week` for correct date bucketing.
- Views format timestamps using the active timezone.

## Money Math

All monetary values are stored as **integer cents** (`amount_cents`) to avoid floating-point precision errors. Currency is stored as a string column defaulting to `"usd"`. Conversion to dollars (`amount_cents / 100.0`) happens only at the display layer via `amount_dollars` helper methods on the Charge and Dispute models.

## Data Model

```
charges(id, external_id UNIQUE, amount_cents, currency, created_at, updated_at)
disputes(id, charge_id FK, external_id UNIQUE, status, opened_at, closed_at,
         amount_cents, currency, external_payload JSONB, created_at, updated_at)
case_actions(id, dispute_id FK, actor, action, note, details JSONB, created_at, updated_at)
evidences(id, dispute_id FK, kind, metadata JSONB, created_at, updated_at)
webhook_events(id, external_id, event_type, payload JSONB, status, occurred_at,
               processed_at, error_message, created_at, updated_at)
users(id, email_address UNIQUE, password_digest, role, time_zone, created_at, updated_at)
sessions(id, user_id FK, user_agent, ip_address, created_at, updated_at)
```

**Key indexes:** `disputes.status`, `disputes.opened_at`, `disputes.closed_at`, `webhook_events(external_id, event_type)` UNIQUE, `users.email_address` UNIQUE, `users.role`.

**Deviation from suggested schema:** Added `webhook_events` table (not in the suggested schema) as the idempotency layer. This gives us an auditable record of every webhook received, its processing status, and any error messages — useful for debugging duplicate or failed deliveries.

## Webhook API

### POST /webhooks/disputes

Accepts JSON payloads for dispute lifecycle events. No authentication required.

**Required fields:**

| Field | Type | Description |
|-------|------|-------------|
| event_id | string | Unique event identifier |
| event_type | string | One of: `dispute.opened`, `dispute.updated`, `dispute.closed` |
| dispute_external_id | string | External dispute identifier |
| charge_external_id | string | External charge identifier |
| amount | integer | Amount in cents |
| currency | string | Currency code (e.g., "usd") |
| status | string | Dispute status |
| occurred_at | string | ISO 8601 timestamp |

**Optional fields:** `outcome` (for `dispute.closed` events: "won" or "lost")

**Responses:**

| Status | Body | Meaning |
|--------|------|---------|
| 200 | `{ "status": "accepted", "webhook_event_id": N }` | New event accepted and enqueued |
| 200 | `{ "status": "duplicate", "webhook_event_id": N }` | Duplicate event (idempotent) |
| 422 | `{ "status": "error", "message": "..." }` | Missing required fields |

### Sample Scripts

```bash
# Single dispute.opened event (configurable via BASE_URL env var)
./scripts/post_webhook.sh

# Full lifecycle: opened → needs_evidence → awaiting_decision → won/lost
ruby scripts/send_sample_events.rb

# Custom base URL
BASE_URL=http://localhost:4000 ruby scripts/send_sample_events.rb
```

## Running Tests

```bash
bundle exec rspec           # Full suite (89 specs)
bundle exec rspec spec/models/          # Model specs only
bundle exec rspec spec/requests/        # Request specs only
bundle exec rspec spec/services/        # Service specs only
```

## Rake Tasks

```bash
rake users:create[email,password,role]  # Create a single user
rake users:seed                          # Create default dev users (admin/reviewer/read_only)
rake charges:generate[count]             # Generate sample charges
rake db:seed                             # Seed users + sample charges + disputes
```
