# frozen_string_literal: true

FactoryBot.define do
  factory :card do
    name { Faker::Company.name }
    description { Faker::Lorem.sentence }
    level { :local }
    association :niche
    special { false }

    trait :local do
      level { :local }
    end

    trait :city do
      level { :city }
    end

    trait :federal do
      level { :federal }
    end

    trait :global do
      level { :global }
    end

    trait :special do
      special { true }
      special_type { Card::SPECIAL_TYPES.sample }
    end
  end

  factory :quest do
    title { Faker::Lorem.sentence(word_count: 4) }
    description { Faker::Lorem.paragraph }
    instructions { Faker::Lorem.paragraph }
    quest_type { :collaboration }
    time_limit_minutes { 5 }
    reward_chips { 1 }
    difficulty { :medium }
    active { true }

    trait :collaboration do
      quest_type { :collaboration }
    end

    trait :networking do
      quest_type { :networking }
    end

    trait :unconventional do
      quest_type { :unconventional }
      reward_chips { 3 }
    end

    trait :easy do
      difficulty { :easy }
      reward_chips { 1 }
    end

    trait :hard do
      difficulty { :hard }
      reward_chips { 3 }
    end

    trait :inactive do
      active { false }
    end
  end

  factory :game_session do
    name { "Игра #{Faker::Number.number(digits: 4)}" }
    status { :waiting }
    current_round { 0 }
    max_rounds { 10 }
    max_participants { 8 }
    join_code { SecureRandom.alphanumeric(6).upcase }
    association :moderator, factory: :partner

    trait :active do
      status { :active }
      current_round { 1 }
      started_at { Time.current }
    end

    trait :voting do
      status { :voting }
      current_round { 1 }
    end

    trait :finished do
      status { :finished }
      current_round { 10 }
      finished_at { Time.current }
    end

    trait :with_participants do
      after(:create) do |session|
        create_list(:game_participant, 4, game_session: session)
      end
    end
  end

  factory :game_participant do
    association :game_session
    association :partner
    position { 1 }
    chips { 0 }
    current_level { :local }
    sequence(:turn_order)
    is_current_turn { false }

    trait :current_turn do
      is_current_turn { true }
    end

    trait :advanced do
      position { 25 }
      current_level { :federal }
      chips { 5 }
    end
  end

  factory :partner_quest do
    association :partner
    association :quest
    status { :assigned }
    expires_at { 5.minutes.from_now }

    trait :in_progress do
      status { :in_progress }
      started_at { Time.current }
    end

    trait :completed do
      status { :completed }
      started_at { 10.minutes.ago }
      completed_at { Time.current }
      chips_earned { 1 }
    end

    trait :failed do
      status { :failed }
    end
  end
end
