# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Calculator' do
  let(:partner) { create(:partner, :complete) }
  let(:target) { create(:partner, :complete) }
  let(:token) { generate_jwt_token(partner) }
  let(:headers) { { 'Authorization' => "Bearer #{token}" } }

  def generate_jwt_token(partner)
    JWT.encode(
      { partner_id: partner.id, exp: 24.hours.from_now.to_i },
      Rails.application.credentials.secret_key_base || 'test_secret'
    )
  end

  before do
    create(:partner_kpi, partner: partner, average_check: 5000, monthly_clients: 100)
    create(:partner_kpi, partner: target, average_check: 8000, monthly_clients: 80)
  end

  describe 'POST /api/v1/calculator/compatibility' do
    let(:params) do
      { partner1_id: partner.id, partner2_id: target.id }
    end

    it 'calculates compatibility between two partners' do
      post '/api/v1/calculator/compatibility', params: params, headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_response['data']['compatibility']).to include(
        'score',
        'percentage',
        'details',
        'recommendation'
      )
    end

    it 'includes partner information' do
      post '/api/v1/calculator/compatibility', params: params, headers: headers

      expect(json_response['data']).to include('partner1', 'partner2')
    end

    it 'returns score between 0 and 1' do
      post '/api/v1/calculator/compatibility', params: params, headers: headers

      score = json_response['data']['compatibility']['score']
      expect(score).to be_between(0, 1)
    end
  end

  describe 'POST /api/v1/calculator/roi' do
    let(:params) do
      { initiator_id: partner.id, target_id: target.id }
    end

    it 'calculates ROI for potential collaboration' do
      post '/api/v1/calculator/roi', params: params, headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_response['data']['roi']).to include(
        'roi',
        'projected_revenue',
        'total_cost',
        'net_profit'
      )
    end

    it 'includes detailed breakdown' do
      post '/api/v1/calculator/roi', params: params, headers: headers

      expect(json_response['data']['roi']['details']).to include(
        'revenue_components',
        'synergy',
        'costs'
      )
    end

    context 'with custom parameters' do
      let(:params) do
        {
          initiator_id: partner.id,
          target_id: target.id,
          marketing_budget: 25_000,
          operational_costs: 10_000
        }
      end

      it 'uses custom parameters in calculation' do
        post '/api/v1/calculator/roi', params: params, headers: headers

        costs = json_response['data']['roi']['details']['costs']
        expect(costs['marketing_budget']).to eq(25_000)
        expect(costs['operational_costs']).to eq(10_000)
      end
    end
  end

  describe 'POST /api/v1/calculator/partner_score' do
    let(:params) { { partner_id: target.id } }

    it 'calculates total partner score' do
      post '/api/v1/calculator/partner_score', params: params, headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_response['data']).to include(
        'partner',
        'total_score',
        'compatibility',
        'roi',
        'recommendation'
      )
    end

    it 'returns total score between 0 and 1' do
      post '/api/v1/calculator/partner_score', params: params, headers: headers

      score = json_response['data']['total_score']
      expect(score).to be_between(0, 1)
    end

    it 'includes recommendation with priority' do
      post '/api/v1/calculator/partner_score', params: params, headers: headers

      recommendation = json_response['data']['recommendation']
      expect(recommendation).to include('level', 'message', 'priority')
    end
  end

  private

  def json_response
    JSON.parse(response.body)
  end
end
