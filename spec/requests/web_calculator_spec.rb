# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Web::Calculator' do
  let(:initiator) { create(:partner, :complete, company_name: 'Initiator Partner') }
  let(:target) { create(:partner, :complete, company_name: 'Target Partner', level: :city) }

  before do
    create(:partner_kpi, partner: initiator, average_check: 5000, monthly_clients: 100, nps_score: 80, deal_cycle_days: 20)
    create(:partner_kpi, partner: target, average_check: 8000, monthly_clients: 80, nps_score: 75, deal_cycle_days: 24)
  end

  describe 'GET /calculator' do
    it 'renders the calculator page with default partner selection' do
      get '/calculator'

      expect(response).to have_http_status(:ok)
      expect(inertia).to be_inertia_response
      expect(inertia).to render_component('web/calculator/index')
      expect(inertia.props['partner_options']).to be_an(Array)
      expect(inertia.props['onboarding_steps']).to be_an(Array)
    end

    it 'calculates compatibility and ROI for a selected pair' do
      get '/calculator', params: { initiator_id: initiator.id, target_id: target.id }

      expect(response).to have_http_status(:ok)
      expect(inertia.props['selection']['initiator_id']).to eq(initiator.id)
      expect(inertia.props['selection']['target_id']).to eq(target.id)
      expect(inertia.props['compatibility']).to include('score', 'percentage', 'recommendation')
      expect(inertia.props['roi']).to include('roi', 'projected_revenue', 'total_cost', 'net_profit')
    end
  end
end
