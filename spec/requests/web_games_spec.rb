# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Web::Games' do
  let(:moderator) { create(:partner, :complete, company_name: 'Moderator Studio') }
  let(:joiner) { create(:partner, :complete, company_name: 'Guest Studio', rating: 4.2) }

  let(:create_params) do
    {
      partner_id: moderator.id,
      game_session: {
        name: 'Collabix live room',
        max_rounds: 8,
        max_participants: 6
      }
    }
  end

  describe 'GET /game' do
    before do
      moderator
      joiner
    end

    it 'renders the room lobby' do
      get '/game', params: { partner_id: moderator.id }

      expect(response).to have_http_status(:ok)
      expect(inertia).to be_inertia_response
      expect(inertia).to render_component('web/games/index')
      expect(inertia.props['current_partner']['company_name']).to eq('Moderator Studio')
    end
  end

  describe 'POST /game' do
    it 'creates a room and redirects to the live room shell' do
      post '/game', params: create_params

      session = GameSession.order(:created_at).last
      expect(session.name).to eq('Collabix live room')
      expect(session.moderator_id).to eq(moderator.id)
      expect(session.game_participants.count).to eq(1)

      expect(response).to redirect_to("/game/#{session.id}?partner_id=#{moderator.id}")

      follow_redirect!

      expect(response).to have_http_status(:ok)
      expect(inertia).to be_inertia_response
      expect(inertia).to render_component('web/games/show')
      expect(inertia.props['room']['join_code']).to eq(session.join_code)
      expect(inertia.props['room']['participants_count']).to eq(1)
    end
  end

  describe 'POST /game/join' do
    let!(:session) do
      game_session = create(:game_session, moderator: moderator)
      game_session.add_participant(moderator)
      game_session
    end

    it 'allows another partner to join by code' do
      post '/game/join', params: {
        partner_id: joiner.id,
        join: { join_code: session.join_code }
      }

      expect(response).to redirect_to("/game/#{session.id}?partner_id=#{joiner.id}")

      follow_redirect!

      expect(response).to have_http_status(:ok)
      expect(inertia).to render_component('web/games/show')
      expect(inertia.props['room']['participants_count']).to eq(2)
      participant_names = inertia.props['room']['participants'].map { |participant| participant['partner']['company_name'] }
      expect(participant_names).to include('Moderator Studio', 'Guest Studio')
    end
  end
end
