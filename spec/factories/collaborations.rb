# frozen_string_literal: true

FactoryBot.define do
  factory :collaboration do
    title { Faker::Lorem.sentence(word_count: 5) }
    description { Faker::Lorem.paragraph }
    status { :draft }
    association :initiator, factory: :partner

    trait :with_target do
      association :target, factory: :partner
    end

    trait :proposed do
      status { :proposed }
      association :target, factory: :partner
    end

    trait :negotiating do
      status { :negotiating }
      association :target, factory: :partner
    end

    trait :agreed do
      status { :agreed }
      association :target, factory: :partner
      agreed_at { Time.current }
    end

    trait :completed do
      status { :completed }
      association :target, factory: :partner
      agreed_at { 1.week.ago }
      completed_at { Time.current }
    end

    trait :rejected do
      status { :rejected }
      association :target, factory: :partner
    end

    trait :with_hypotheses do
      hypotheses do
        [
          { title: 'Гипотеза 1', description: 'Описание первой гипотезы' },
          { title: 'Гипотеза 2', description: 'Описание второй гипотезы' },
          { title: 'Гипотеза 3', description: 'Описание третьей гипотезы' }
        ]
      end
    end

    trait :with_card do
      association :card
    end

    trait :with_quest do
      association :quest
    end

    trait :in_game do
      association :game_session
      round { 1 }
    end

    trait :with_roi do
      estimated_roi { Faker::Number.between(from: 50, to: 300) }
      roi_calculation do
        {
          revenue_components: {
            cross_audience_value: 50_000,
            new_product_value: 80_000,
            brand_exposure_value: 5_000
          },
          synergy: { compatibility_score: 0.75, multiplier: 1.3 },
          costs: {
            time_investment: 20_000,
            marketing_budget: 15_000,
            operational_costs: 5_000,
            platform_commission: 6_750
          }
        }
      end
    end
  end

  factory :collaboration_vote do
    association :game_session
    association :voter, factory: :partner
    association :collaboration
    round { 1 }
  end
end
