# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Llm::IdeationEvaluator do
  it 'shows a positive utility delta for the checked-in candidate dataset' do
    report = described_class.call(Rails.root.join('config/llm_ideation_eval.yml'))

    expect(report[:cases]).to eq(3)
    expect(report[:candidate_average]).to be > report[:baseline_average]
    expect(report[:passed]).to be(true)
  end
end
