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

    it 'rounds compatibility detail values for display' do
      allow(CompatibilityCalculatorService).to receive(:call).and_return(
        score: 0.812345,
        percentage: 81.2345,
        details: {
          niche_match: 1.0,
          geo_match: 0.333333333333,
          kpi_match: 0.9500000000000001,
          service_complementarity: BigDecimal('0.4648484848484848484848484848')
        },
        recommendation: { message: 'Тестовая рекомендация' },
        weights_used: {}
      )

      get '/calculator', params: { initiator_id: initiator.id, target_id: target.id }

      expect(inertia.props['compatibility']['score']).to eq(0.8123)
      expect(inertia.props['compatibility']['percentage']).to eq(81.23)
      expect(inertia.props['compatibility']['details']).to include(
        'geo_match' => 0.33,
        'kpi_match' => 0.95,
        'service_complementarity' => 0.46
      )
    end
  end
end
