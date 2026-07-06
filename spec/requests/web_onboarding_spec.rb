# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Web::Onboarding' do
  let(:niche) { create(:niche, name: 'Маркетинг') }
  let(:location) { create(:location, name: 'Москва') }

  let(:draft_params) do
    {
      onboarding: {
        company_name: 'Drafted Studio',
        website: 'https://drafted.example',
        inn: '7701234567',
        description: 'Creative collaboration studio',
        contact_email: 'drafted@example.com',
        contact_phone: '+79990000000',
        telegram_username: '@drafted_studio',
        collaboration_budget: '150000',
        niche_id: niche.id,
        location_id: location.id,
        level: 'city',
        partner_type: 'marketing',
        average_check: '45000',
        nps_score: '82',
        deal_cycle_days: '18',
        monthly_clients: '120',
        conversion_rate: '7.5',
        service_name: 'Co-marketing launch',
        service_price_from: '50000',
        service_price_to: '90000',
        service_duration_days: '14',
        llm_assistance_enabled: '1'
      }
    }
  end

  describe 'GET /onboarding' do
    it 'renders the onboarding page' do
      get '/onboarding'

      expect(response).to have_http_status(:ok)
      expect(inertia).to be_inertia_response
      expect(inertia).to render_component('web/onboarding/index')
      expect(inertia.props['status']).to include('state', 'title', 'text')
    end
  end

  describe 'POST /onboarding/draft' do
    it 'stores the draft in session and returns it on the next request' do
      post '/onboarding/draft', params: draft_params

      expect(response).to redirect_to('/onboarding')

      follow_redirect!

      expect(response).to have_http_status(:ok)
      expect(inertia.props['status']['state']).to eq('draft')
      expect(inertia.props['draft']['company_name']).to eq('Drafted Studio')
    end
  end

  describe 'POST /onboarding/submit' do
    it 'creates a partner profile and persists the saved state' do
      expect do
        post '/onboarding/submit', params: draft_params
      end.to change(Partner, :count).by(1)

      expect(response).to redirect_to('/onboarding')

      follow_redirect!

      expect(response).to have_http_status(:ok)
      expect(inertia.props['status']['state']).to eq('saved')
      expect(inertia.props['profile']['company_name']).to eq('Drafted Studio')
      expect(inertia.props['profile']['services']).not_to be_empty
      expect(inertia.props['profile']['llm_assistance_enabled']).to be(true)
      expect(Partner.find_by!(contact_email: 'drafted@example.com').llm_consent_at).to be_present
    end

    it 'revokes LLM consent when the opt-in is cleared' do
      post '/onboarding/submit', params: draft_params
      partner = Partner.find_by!(contact_email: 'drafted@example.com')

      post '/onboarding/submit', params: {
        onboarding: draft_params.fetch(:onboarding).merge(llm_assistance_enabled: '0')
      }

      expect(partner.reload.llm_consent_at).to be_nil
    end
  end

  describe 'DELETE /onboarding' do
    it 'clears the saved onboarding state' do
      post '/onboarding/draft', params: draft_params
      delete '/onboarding'

      expect(response).to redirect_to('/onboarding')

      follow_redirect!

      expect(response).to have_http_status(:ok)
      expect(inertia.props['status']['state']).to eq('empty')
    end
  end
end
