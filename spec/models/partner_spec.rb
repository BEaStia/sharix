# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Partner do
  describe 'validations' do
    subject { build(:partner) }

    it { is_expected.to validate_presence_of(:company_name) }
    it { is_expected.to validate_presence_of(:contact_email) }
    it { is_expected.to validate_uniqueness_of(:contact_email).case_insensitive }
    it { is_expected.to validate_uniqueness_of(:telegram_id).allow_nil }
    it { is_expected.to validate_uniqueness_of(:inn).allow_nil }
    it { is_expected.to validate_numericality_of(:collaboration_budget).is_greater_than_or_equal_to(0).allow_nil }
    it { is_expected.to validate_numericality_of(:rating).is_in(0..5) }
  end

  describe 'associations' do
    it { is_expected.to have_many(:partner_niches).dependent(:destroy) }
    it { is_expected.to have_many(:niches).through(:partner_niches) }
    it { is_expected.to have_many(:partner_locations).dependent(:destroy) }
    it { is_expected.to have_many(:locations).through(:partner_locations) }
    it { is_expected.to have_many(:services).dependent(:destroy) }
    it { is_expected.to have_many(:partner_kpis).dependent(:destroy) }
    it { is_expected.to have_many(:initiated_collaborations).dependent(:destroy) }
    it { is_expected.to have_many(:game_participants).dependent(:destroy) }
  end

  describe 'enums' do
    it { is_expected.to define_enum_for(:partner_type).with_values(owner: 0, marketing: 1, self_employed: 2).with_prefix }
    it { is_expected.to define_enum_for(:level).with_values(local: 0, city: 1, federal: 2, global: 3).with_prefix }
  end

  describe 'scopes' do
    let!(:verified_partner) { create(:partner, verified: true) }
    let!(:unverified_partner) { create(:partner, verified: false) }
    let!(:active_partner) { create(:partner, active: true) }
    let!(:inactive_partner) { create(:partner, active: false) }

    describe '.verified' do
      it 'returns only verified partners' do
        expect(described_class.verified).to include(verified_partner)
        expect(described_class.verified).not_to include(unverified_partner)
      end
    end

    describe '.active' do
      it 'returns only active partners' do
        expect(described_class.active).to include(active_partner)
        expect(described_class.active).not_to include(inactive_partner)
      end
    end
  end

  describe '#current_kpi' do
    let(:partner) { create(:partner) }

    it 'returns the most recent KPI' do
      old_kpi = create(:partner_kpi, partner: partner, recorded_at: 1.week.ago)
      new_kpi = create(:partner_kpi, partner: partner, recorded_at: Time.current)

      expect(partner.current_kpi).to eq(new_kpi)
    end

    it 'returns nil when no KPIs exist' do
      expect(partner.current_kpi).to be_nil
    end
  end

  describe '#collaboration_success_rate' do
    let(:partner) { create(:partner, completed_collaborations_count: 8, total_collaborations_count: 10) }

    it 'calculates success rate correctly' do
      expect(partner.collaboration_success_rate).to eq(80.0)
    end

    context 'when no collaborations' do
      let(:partner) { create(:partner, total_collaborations_count: 0) }

      it 'returns 0' do
        expect(partner.collaboration_success_rate).to eq(0.0)
      end
    end
  end

  describe '#add_chips!' do
    let(:partner) { create(:partner, chips_count: 5) }

    it 'increments chips count' do
      partner.add_chips!(3)
      expect(partner.reload.chips_count).to eq(8)
    end
  end
end
