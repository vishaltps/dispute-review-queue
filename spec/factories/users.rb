FactoryBot.define do
  factory :user do
    email_address { Faker::Internet.email }
    password { "password123" }
    role { "read_only" }
    time_zone { "America/New_York" }

    trait :admin do
      role { "admin" }
    end

    trait :reviewer do
      role { "reviewer" }
    end
  end
end
