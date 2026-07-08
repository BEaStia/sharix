# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Card seed invariants' do
  it 'keeps forty regular cards per board level and twelve special cards' do
    load Rails.root.join('db/seeds.rb')

    expect(Card.regular.group(:level).count).to include(
      'local' => 40,
      'city' => 40,
      'federal' => 40,
      'global' => 40
    )
    expect(Card.special_cards.count).to eq(12)
  end
end
