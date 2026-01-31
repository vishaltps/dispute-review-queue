#!/usr/bin/env bash
# Post a single webhook event to the local server.
# Usage: ./scripts/post_webhook.sh
#   or:  BASE_URL=http://localhost:4000 ./scripts/post_webhook.sh

BASE_URL="${BASE_URL:-http://localhost:3000}"

echo "==> Sending dispute.opened event..."
curl -s -X POST "$BASE_URL/webhooks/disputes" \
  -H "Content-Type: application/json" \
  -d '{
    "event_id": "evt_001",
    "event_type": "dispute.opened",
    "dispute_external_id": "dp_001",
    "charge_external_id": "ch_001",
    "amount": 5000,
    "currency": "usd",
    "status": "open",
    "occurred_at": "2026-01-30T12:00:00Z"
  }' | python3 -m json.tool 2>/dev/null || echo ""

echo ""
echo "Done. Check the app at $BASE_URL/disputes"
