# frozen_string_literal: true

FactoryBot.define do
  factory :niche do
    name { %w[Психология Нутрициология Маркетинг Финансы Юриспруденция].sample }
    description { Faker::Lorem.sentence }
    level { :local }

    trait :local do
      level { :local }
      name { %w[Психолог Нутрициолог Репетитор Массажист Фотограф].sample }
    end

    trait :city do
      level { :city }
      name { %w[Кафе Кинотеатр Фитнес-центр Автомойка Салон\ красоты].sample }
    end

    trait :federal do
      level { :federal }
      name { %w[Сбер Аэрофлот МТС Яндекс Ozon].sample }
    end

    trait :global do
      level { :global }
      name { %w[Nike Apple Tesla Netflix Amazon].sample }
    end

    trait :with_parent do
      association :parent, factory: :niche
    end

    trait :with_children do
      after(:create) do |niche|
        create_list(:niche, 3, parent: niche)
      end
    end
  end

  factory :partner_niche do
    association :partner
    association :niche
    primary { false }

    trait :primary do
      primary { true }
    end
  end

  factory :niche_complementarity do
    association :niche
    association :complementary_niche, factory: :niche
    compatibility_score { Faker::Number.between(from: 0.5, to: 1.0).round(2) }
    relationship { %w[chain synergy cross_sell].sample }

    trait :chain do
      relationship { 'chain' }
      compatibility_score { 1.0 }
    end

    trait :synergy do
      relationship { 'synergy' }
      compatibility_score { 0.8 }
    end

    trait :cross_sell do
      relationship { 'cross_sell' }
      compatibility_score { 0.6 }
    end
  end
end
