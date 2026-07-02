# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Web::Partners' do
  let(:partner) { create(:partner, :complete) }
  let(:other_partner) { create(:partner, :complete, company_name: 'Other Partner', level: :city) }

  describe 'GET /partners' do
    before do
      partner
      other_partner
    end

    it 'renders the partners catalog as an inertia page' do
      get '/partners'

      expect(response).to have_http_status(:ok)
      expect(inertia).to be_inertia_response
      expect(inertia).to render_component('web/partners/index')
      expect(inertia.props['partners']).to be_an(Array)
      expect(inertia.props['meta']).to include('current_page', 'total_pages', 'total_count', 'per_page')
    end

    it 'filters partners by level' do
      get '/partners', params: { level: 'city' }

      expect(response).to have_http_status(:ok)
      company_names = inertia.props['partners'].map { |item| item['company_name'] }
      expect(company_names).to include('Other Partner')
      expect(company_names).not_to include(partner.company_name)
    end

    it 'shows an empty state when nothing matches' do
      get '/partners', params: { q: 'missing-term-123' }

      expect(response).to have_http_status(:ok)
      expect(inertia.props['partners']).to eq([])
      expect(inertia.props['empty_state']).to include('title', 'text')
    end
  end

  describe 'GET /partners/:id' do
    it 'renders a partner profile' do
      get "/partners/#{partner.id}"

      expect(response).to have_http_status(:ok)
      expect(inertia).to be_inertia_response
      expect(inertia).to render_component('web/partners/show')
      expect(inertia.props['partner']['company_name']).to eq(partner.company_name)
      expect(inertia.props['top_matches']).to be_an(Array)
    end

    it 'returns 404 for an unknown partner' do
      get '/partners/non-existent-id'

      expect(response).to have_http_status(:not_found)
    end
  end
end
