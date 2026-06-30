# frozen_string_literal: true

FactoryBot.define do
  factory :location do
    name { Faker::Address.city }
    location_type { :city }

    trait :city do
      location_type { :city }
      name { Faker::Address.city }
    end

    trait :region do
      location_type { :region }
      name { Faker::Address.state }
    end

    trait :country do
      location_type { :country }
      name { Faker::Address.country }
    end

    trait :with_parent do
      association :parent, factory: :location
    end
  end

  factory :partner_location do
    association :partner
    association :location
    primary { false }

    trait :primary do
      primary { true }
    end
  end
end
