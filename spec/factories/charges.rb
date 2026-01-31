FactoryBot.define do
  factory :charge do
    external_id { "ch_#{SecureRandom.hex(12)}" }
    amount_cents { Faker::Number.between(from: 100, to: 100_000) }
    currency { "usd" }
  end
end
