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
    end

    it 'renders the room lobby' do
      get '/game', params: { partner_id: moderator.id }

      expect(response).to have_http_status(:ok)
      expect(inertia).to be_inertia_response
      expect(inertia).to render_component('web/games/index')
      expect(inertia.props['current_partner']['company_name']).to eq('Moderator Studio')
      expect(inertia.props['room_options']['max_participants']).to eq([2, 4, 6])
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

  describe 'GET /game/:id' do
    let!(:session) do
      game_session = create(:game_session, moderator: moderator)
      game_session.add_participant(moderator)
      game_session.add_participant(joiner)
      game_session.start_game!
      game_session.current_participant.update!(position: 18)
      game_session.update!(current_turn_started_at: Time.current)
      game_session
    end

    it 'renders the live turn timer payload' do
      get "/game/#{session.id}", params: { partner_id: moderator.id }

      expect(response).to have_http_status(:ok)
      expect(inertia).to render_component('web/games/show')
      expect(inertia.props['room']['current_turn']['time_limit_seconds']).to eq(120)
      expect(inertia.props['room']['current_turn']['turn_ends_at']).to be_present
      expect(inertia.props['room']['state']['current_turn_started_at']).to be_present
    end
  end

  describe 'GET /game/:id/state' do
    let!(:session) do
      game_session = create(:game_session, moderator: moderator)
      game_session.add_participant(moderator)
      game_session.add_participant(joiner)
      game_session.start_game!
      game_session
    end

    it 'returns the latest room snapshot for reconnect' do
      get "/game/#{session.id}/state", params: { partner_id: moderator.id }, as: :json

      expect(response).to have_http_status(:ok)
      payload = JSON.parse(response.body)
      expect(payload['room']['id']).to eq(session.id)
      expect(payload['room']['current_round']).to eq(1)
      expect(payload['current_partner']['id']).to eq(moderator.id)
      expect(payload['actions']['state_path']).to include("/game/#{session.id}/state")
    end
  end

  describe 'POST /game/:id/vote' do
    let!(:session) do
      game_session = create(:game_session, moderator: moderator)
      game_session.add_participant(moderator)
      game_session.add_participant(joiner)
      game_session.update!(status: :voting, current_round: 1)
      game_session
    end

    let!(:moderator_collaboration) do
      create(
        :collaboration,
        :proposed,
        :with_hypotheses,
        :in_game,
        game_session: session,
        initiator: moderator,
        target: joiner,
        round: 1
      )
    end

    let!(:joiner_collaboration) do
      create(
        :collaboration,
        :proposed,
        :with_hypotheses,
        :in_game,
        game_session: session,
        initiator: joiner,
        target: moderator,
        round: 1
      )
    end

    it 'records a vote and advances the round when the round is complete' do
      post "/game/#{session.id}/vote", params: {
        partner_id: moderator.id,
        collaboration_id: joiner_collaboration.id
      }

      expect(response).to redirect_to("/game/#{session.id}?partner_id=#{moderator.id}")
      expect(session.votes.count).to eq(1)

      post "/game/#{session.id}/vote", params: {
        partner_id: joiner.id,
        collaboration_id: moderator_collaboration.id
      }

      expect(response).to redirect_to("/game/#{session.id}?partner_id=#{joiner.id}")
      expect(session.reload.status_active?).to be(true)
      expect(session.current_round).to eq(2)
      expect(session.current_participant).to be_present
    end
  end

  describe 'POST /game/:id/propose_final' do
    let!(:session) do
      game_session = create(:game_session, moderator: moderator)
      game_session.add_participant(moderator)
      game_session.add_participant(joiner)
      game_session.update!(status: :finished, is_final_round: true, finished_at: Time.current)
      game_session
    end

    it 'creates a final collaboration in the finished room' do
      allow(RoiCalculatorService).to receive(:call).and_return({ roi: 180, details: { synergy: { multiplier: 1.2 } } })

      post "/game/#{session.id}/propose_final", params: {
        partner_id: moderator.id,
        target_partner_id: joiner.id,
        title: 'Final partnership',
        description: 'Launch a co-marketing sprint',
        hypotheses: ['Shared audience', 'Fast launch', 'Brand lift']
      }

      expect(response).to redirect_to("/game/#{session.id}?partner_id=#{moderator.id}")
      collaboration = session.collaborations.order(:created_at).last
      expect(collaboration.title).to eq('Final partnership')
      expect(collaboration.target_id).to eq(joiner.id)
      expect(collaboration.estimated_roi).to eq(180)
    end
  end

  describe 'POST /game/:id/sign_agreement' do
    let!(:session) do
      game_session = create(:game_session, moderator: moderator)
      game_session.add_participant(moderator)
      game_session.add_participant(joiner)
      game_session.update!(status: :finished, is_final_round: true, finished_at: Time.current)
      game_session
    end

    let!(:collaboration) do
      create(
        :collaboration,
        :proposed,
        :with_hypotheses,
        :in_game,
        game_session: session,
        initiator: moderator,
        target: joiner,
        round: 1
      )
    end

    it 'signs the agreement and awards bonus chips' do
      post "/game/#{session.id}/sign_agreement", params: {
        partner_id: moderator.id,
        collaboration_id: collaboration.id,
        agreement_text: 'We agree to run the pilot and exchange leads.'
      }

      expect(response).to redirect_to("/game/#{session.id}?partner_id=#{moderator.id}")
      expect(collaboration.reload.agreement_signed).to be(true)
      expect(collaboration.agreement_text).to eq('We agree to run the pilot and exchange leads.')
      expect(session.game_participants.find_by(partner: moderator).chips).to be > 0
    end
  end

  describe 'POST /game/:id/kick' do
    let!(:session) do
      game_session = create(:game_session, moderator: moderator)
      game_session.add_participant(moderator)
      game_session.add_participant(joiner)
      game_session
    end

    it 'removes a participant from the room' do
      post "/game/#{session.id}/kick", params: {
        partner_id: moderator.id,
        target_partner_id: joiner.id
      }

      expect(response).to redirect_to("/game/#{session.id}?partner_id=#{moderator.id}")
      expect(session.reload.partners.exists?(id: joiner.id)).to be(false)
    end
  end

  describe 'POST /game/:id/ban' do
    let!(:session) do
      game_session = create(:game_session, moderator: moderator)
      game_session.add_participant(moderator)
      game_session.add_participant(joiner)
      game_session
    end

    it 'blocks a participant from rejoining' do
      post "/game/#{session.id}/ban", params: {
        partner_id: moderator.id,
        target_partner_id: joiner.id
      }

      expect(response).to redirect_to("/game/#{session.id}?partner_id=#{moderator.id}")
      expect(session.reload.blocked_partner_ids).to include(joiner.id)
      expect(session.add_participant(joiner)).to be(false)
    end
  end

  describe 'POST /game/:id/force_advance' do
    let!(:session) do
      game_session = create(:game_session, moderator: moderator)
      game_session.add_participant(moderator)
      game_session.add_participant(joiner)
      game_session.start_game!
      game_session
    end

    it 'moves the active turn forward' do
      post "/game/#{session.id}/force_advance", params: { partner_id: moderator.id }

      expect(response).to redirect_to("/game/#{session.id}?partner_id=#{moderator.id}")
      expect(session.reload.status_active? || session.status_voting?).to be(true)
    end
  end
end
