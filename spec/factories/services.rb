# frozen_string_literal: true

FactoryBot.define do
  factory :service do
    association :partner
    association :niche
    name { Faker::Commerce.product_name }
    description { Faker::Lorem.paragraph }
    price_from { Faker::Number.between(from: 1000, to: 10_000) }
    price_to { Faker::Number.between(from: 10_000, to: 50_000) }
    duration_days { Faker::Number.between(from: 1, to: 30) }
    active { true }

    trait :inactive do
      active { false }
    end

    trait :expensive do
      price_from { 50_000 }
      price_to { 200_000 }
    end

    trait :cheap do
      price_from { 100 }
      price_to { 1000 }
    end
  end

  factory :partner_kpi do
    association :partner
    average_check { Faker::Number.between(from: 1000, to: 50_000) }
    nps_score { Faker::Number.between(from: 50, to: 100) }
    deal_cycle_days { Faker::Number.between(from: 1, to: 60) }
    monthly_clients { Faker::Number.between(from: 10, to: 500) }
    conversion_rate { Faker::Number.between(from: 1, to: 15).to_f }
    audience_reach { Faker::Number.between(from: 100, to: 10_000) }
    recorded_at { Time.current }

    trait :high_performance do
      nps_score { 85 }
      conversion_rate { 10.0 }
      monthly_clients { 300 }
    end

    trait :low_performance do
      nps_score { 40 }
      conversion_rate { 2.0 }
      monthly_clients { 20 }
    end
  end
end
