FactoryBot.define do
  factory :dispute do
    charge
    external_id { "dp_#{SecureRandom.hex(12)}" }
    amount_cents { Faker::Number.between(from: 100, to: 50_000) }
    currency { "usd" }
    status { "open" }
    opened_at { Time.current }
    external_payload { { source: "test", event_type: "dispute.opened" } }
  end
end
