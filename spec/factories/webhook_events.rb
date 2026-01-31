FactoryBot.define do
  factory :webhook_event do
    external_id { "evt_#{SecureRandom.hex(12)}" }
    event_type { "dispute.opened" }
    payload { { dispute_external_id: "dp_123", charge_external_id: "ch_456", amount: 1000, currency: "usd" } }
    status { "pending" }
    occurred_at { Time.current }
  end
end
