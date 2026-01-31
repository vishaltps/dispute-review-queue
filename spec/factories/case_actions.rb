FactoryBot.define do
  factory :case_action do
    dispute
    actor { "system" }
    action { "status_changed" }
    note { "Dispute opened via webhook" }
    details { { from: nil, to: "open" } }
  end
end
