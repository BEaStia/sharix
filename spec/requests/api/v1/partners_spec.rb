# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Partners' do
  let(:partner) { create(:partner, :complete) }
  let(:token) { generate_jwt_token(partner) }
  let(:headers) { { 'Authorization' => "Bearer #{token}" } }

  def generate_jwt_token(partner)
    JWT.encode(
      { partner_id: partner.id, exp: 24.hours.from_now.to_i },
      Rails.application.credentials.secret_key_base || 'test_secret'
    )
  end

  describe 'GET /api/v1/partners' do
    before do
      create_list(:partner, 5, :complete)
    end

    it 'returns a list of partners' do
      get '/api/v1/partners', headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_response['data']).to be_an(Array)
      expect(json_response['data'].length).to be >= 5
    end

    it 'includes pagination meta' do
      get '/api/v1/partners', headers: headers

      expect(json_response['meta']).to include(
        'current_page',
        'total_pages',
        'total_count',
        'per_page'
      )
    end

    context 'with filters' do
      let(:niche) { create(:niche) }
      let!(:filtered_partner) { create(:partner, :complete) }

      before do
        create(:partner_niche, partner: filtered_partner, niche: niche)
      end

      it 'filters by niche' do
        get '/api/v1/partners', params: { niche_ids: [niche.id] }, headers: headers

        expect(response).to have_http_status(:ok)
        partner_ids = json_response['data'].map { |p| p['id'] }
        expect(partner_ids).to include(filtered_partner.id)
      end
    end
  end

  describe 'GET /api/v1/partners/:id' do
    let(:target_partner) { create(:partner, :complete) }

    it 'returns partner details' do
      get "/api/v1/partners/#{target_partner.id}", headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_response['data']['id']).to eq(target_partner.id)
      expect(json_response['data']['company_name']).to eq(target_partner.company_name)
    end

    it 'includes services' do
      get "/api/v1/partners/#{target_partner.id}", headers: headers

      expect(json_response['data']).to have_key('services')
    end

    context 'when partner not found' do
      it 'returns 404' do
        get '/api/v1/partners/non-existent-id', headers: headers

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe 'POST /api/v1/partners' do
    let(:valid_params) do
      {
        partner: {
          company_name: 'New Company',
          contact_email: 'new@company.com',
          password: 'password123',
          password_confirmation: 'password123',
          partner_type: 'owner'
        }
      }
    end

    it 'creates a new partner' do
      post '/api/v1/partners', params: valid_params

      expect(response).to have_http_status(:created)
      expect(json_response['data']['company_name']).to eq('New Company')
    end

    it 'returns a JWT token' do
      post '/api/v1/partners', params: valid_params

      expect(json_response['token']).to be_present
    end

    context 'with invalid params' do
      let(:invalid_params) do
        { partner: { company_name: '' } }
      end

      it 'returns 422' do
        post '/api/v1/partners', params: invalid_params

        expect(response).to have_http_status(:unprocessable_entity)
        expect(json_response['errors']).to be_present
      end
    end
  end

  describe 'PUT /api/v1/partners/:id' do
    let(:update_params) do
      { partner: { company_name: 'Updated Company' } }
    end

    it 'updates the partner' do
      put "/api/v1/partners/#{partner.id}", params: update_params, headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_response['data']['company_name']).to eq('Updated Company')
    end

    context 'updating another partner' do
      let(:other_partner) { create(:partner) }

      it 'returns 403' do
        put "/api/v1/partners/#{other_partner.id}", params: update_params, headers: headers

        expect(response).to have_http_status(:forbidden)
      end
    end
  end

  describe 'GET /api/v1/partners/:id/matches' do
    before do
      create_list(:partner, 10, :complete)
    end

    it 'returns matching partners' do
      get "/api/v1/partners/#{partner.id}/matches", headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_response['data']).to be_an(Array)
    end

    it 'includes compatibility scores' do
      get "/api/v1/partners/#{partner.id}/matches", headers: headers

      json_response['data'].each do |match|
        expect(match).to include('total_score', 'compatibility', 'roi')
      end
    end
  end

  describe 'GET /api/v1/partners/search' do
    before do
      create_list(:partner, 10, :complete)
    end

    it 'returns search results with scores' do
      get '/api/v1/partners/search', headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_response['data']).to be_an(Array)
    end

    it 'includes meta information' do
      get '/api/v1/partners/search', headers: headers

      expect(json_response['meta']).to include('total_candidates', 'filters_applied')
    end
  end

  private

  def json_response
    JSON.parse(response.body)
  end
end
