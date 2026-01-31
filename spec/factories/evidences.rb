FactoryBot.define do
  factory :evidence do
    dispute
    kind { "text_note" }
    metadata { { content: "Customer did not receive the product" } }
  end
end
