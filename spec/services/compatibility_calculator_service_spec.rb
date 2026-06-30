# frozen_string_literal: true

require 'rails_helper'

RSpec.describe CompatibilityCalculatorService do
  describe '.call' do
    let(:niche1) { create(:niche, :local) }
    let(:niche2) { create(:niche, :local) }
    let(:location) { create(:location, :city) }

    let(:partner1) do
      create(:partner, :complete).tap do |p|
        p.partner_niches.destroy_all
        p.partner_locations.destroy_all
        create(:partner_niche, partner: p, niche: niche1, primary: true)
        create(:partner_location, partner: p, location: location, primary: true)
      end
    end

    let(:partner2) do
      create(:partner, :complete).tap do |p|
        p.partner_niches.destroy_all
        p.partner_locations.destroy_all
        create(:partner_niche, partner: p, niche: niche2, primary: true)
        create(:partner_location, partner: p, location: location, primary: true)
      end
    end

    subject { described_class.call(partner1, partner2) }

    it 'returns compatibility score between 0 and 1' do
      expect(subject[:score]).to be_between(0, 1)
    end

    it 'returns percentage representation' do
      expect(subject[:percentage]).to be_between(0, 100)
    end

    it 'includes all detail components' do
      expect(subject[:details]).to include(
        :niche_match,
        :geo_match,
        :kpi_match,
        :service_complementarity
      )
    end

    it 'includes recommendation' do
      expect(subject[:recommendation]).to include(:level, :message, :synergy_multiplier)
    end

    context 'when partners share the same niche' do
      let(:niche2) { niche1 }

      it 'returns high niche match' do
        expect(subject[:details][:niche_match]).to eq(1.0)
      end
    end

    context 'when partners are in the same location' do
      it 'returns high geo match' do
        expect(subject[:details][:geo_match]).to eq(1.0)
      end
    end

    context 'when partners have similar KPIs' do
      before do
        create(:partner_kpi, partner: partner1, deal_cycle_days: 14, average_check: 5000, nps_score: 80)
        create(:partner_kpi, partner: partner2, deal_cycle_days: 14, average_check: 5000, nps_score: 80)
      end

      it 'returns high kpi match' do
        expect(subject[:details][:kpi_match]).to be > 0.8
      end
    end

    context 'when niches are complementary' do
      before do
        create(:niche_complementarity, :synergy, niche: niche1, complementary_niche: niche2)
      end

      it 'returns higher service complementarity' do
        expect(subject[:details][:service_complementarity]).to be >= 0.6
      end
    end

    context 'recommendation levels' do
      it 'returns excellent for score > 0.85' do
        allow_any_instance_of(described_class).to receive(:calculate_niche_match).and_return(1.0)
        allow_any_instance_of(described_class).to receive(:calculate_geo_match).and_return(1.0)
        allow_any_instance_of(described_class).to receive(:calculate_kpi_match).and_return(1.0)
        allow_any_instance_of(described_class).to receive(:calculate_service_complementarity).and_return(1.0)

        result = described_class.call(partner1, partner2)
        expect(result[:recommendation][:level]).to eq('excellent')
      end
    end
  end
end
