#!/usr/bin/env ruby
# Send a full dispute lifecycle (opened → updated → closed) to the local server.
# Usage: ruby scripts/send_sample_events.rb
#   or:  BASE_URL=http://localhost:4000 ruby scripts/send_sample_events.rb

require "net/http"
require "json"
require "uri"
require "securerandom"

BASE_URL = ENV.fetch("BASE_URL", "http://localhost:3000")
ENDPOINT = "#{BASE_URL}/webhooks/disputes"

def post_event(payload)
  uri = URI(ENDPOINT)
  http = Net::HTTP.new(uri.host, uri.port)
  request = Net::HTTP::Post.new(uri.path, "Content-Type" => "application/json")
  request.body = payload.to_json

  response = http.request(request)
  result = JSON.parse(response.body)
  puts "  Response (#{response.code}): #{result}"
  result
end

dispute_id = "dp_#{SecureRandom.hex(6)}"
charge_id = "ch_#{SecureRandom.hex(6)}"
amount = rand(1000..50000)

puts "=== Dispute Lifecycle: #{dispute_id} ==="
puts ""

# 1. dispute.opened
puts "1. Sending dispute.opened..."
post_event(
  event_id: "evt_#{SecureRandom.hex(8)}",
  event_type: "dispute.opened",
  dispute_external_id: dispute_id,
  charge_external_id: charge_id,
  amount: amount,
  currency: "usd",
  status: "open",
  occurred_at: Time.now.utc.iso8601
)
puts ""

sleep 1

# 2. dispute.updated → needs_evidence
puts "2. Sending dispute.updated (needs_evidence)..."
post_event(
  event_id: "evt_#{SecureRandom.hex(8)}",
  event_type: "dispute.updated",
  dispute_external_id: dispute_id,
  charge_external_id: charge_id,
  amount: amount,
  currency: "usd",
  status: "needs_evidence",
  occurred_at: Time.now.utc.iso8601
)
puts ""

sleep 1

# 3. dispute.updated → awaiting_decision
puts "3. Sending dispute.updated (awaiting_decision)..."
post_event(
  event_id: "evt_#{SecureRandom.hex(8)}",
  event_type: "dispute.updated",
  dispute_external_id: dispute_id,
  charge_external_id: charge_id,
  amount: amount,
  currency: "usd",
  status: "awaiting_decision",
  occurred_at: Time.now.utc.iso8601
)
puts ""

sleep 1

# 4. dispute.closed → won
outcome = %w[won lost].sample
puts "4. Sending dispute.closed (#{outcome})..."
post_event(
  event_id: "evt_#{SecureRandom.hex(8)}",
  event_type: "dispute.closed",
  dispute_external_id: dispute_id,
  charge_external_id: charge_id,
  amount: amount,
  currency: "usd",
  status: outcome,
  outcome: outcome,
  occurred_at: Time.now.utc.iso8601
)
puts ""

puts "=== Done! Dispute #{dispute_id} is now #{outcome}. ==="
puts "View it at: #{BASE_URL}/disputes"
