# frozen_string_literal: true

FactoryBot.define do
  factory :partner do
    company_name { Faker::Company.name }
    contact_email { Faker::Internet.unique.email }
    password { 'password123' }
    password_confirmation { 'password123' }
    partner_type { :owner }
    level { :local }
    collaboration_budget { Faker::Number.between(from: 10_000, to: 500_000) }
    verified { true }
    active { true }
    rating { Faker::Number.between(from: 3.0, to: 5.0).round(2) }
    chips_count { 0 }
    jti { SecureRandom.uuid }

    trait :with_kpi do
      after(:create) do |partner|
        create(:partner_kpi, partner: partner)
      end
    end

    trait :with_niches do
      after(:create) do |partner|
        create_list(:partner_niche, 2, partner: partner)
      end
    end

    trait :with_locations do
      after(:create) do |partner|
        create_list(:partner_location, 1, partner: partner)
      end
    end

    trait :with_services do
      after(:create) do |partner|
        create_list(:service, 3, partner: partner)
      end
    end

    trait :complete do
      with_kpi
      with_niches
      with_locations
      with_services
    end

    trait :city_level do
      level { :city }
    end

    trait :federal_level do
      level { :federal }
    end

    trait :global_level do
      level { :global }
    end

    trait :unverified do
      verified { false }
    end

    trait :self_employed do
      partner_type { :self_employed }
    end

    trait :marketing do
      partner_type { :marketing }
    end

    trait :with_telegram do
      sequence(:telegram_id) { |n| (100_000_000 + n).to_s }
      telegram_username { "user_#{SecureRandom.hex(3)}" }
    end
  end
end
