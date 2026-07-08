# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Game::Sessions' do
  describe 'GET /api/v1/game/sessions/:id/state' do
    it 'exposes pending agreement confirmations in round collaborations' do
      moderator = create(:partner, :complete, company_name: 'Moderator Studio')
      joiner = create(:partner, :complete, company_name: 'Guest Studio')
      session = create(:game_session, moderator: moderator)
      session.add_participant(moderator)
      session.add_participant(joiner)
      session.update!(status: :finished, current_round: 1, is_final_round: true, finished_at: Time.current)
      collaboration = create(:collaboration, :proposed, :with_hypotheses, :in_game, game_session: session, initiator: moderator, target: joiner, round: 1)
      GameEngineService.new(session, moderator).sign_agreement!(
        collaboration_id: collaboration.id,
        agreement_text: 'We agree to run the pilot and exchange leads.'
      )

      get "/api/v1/game/sessions/#{session.id}/state", headers: auth_headers(moderator)

      expect(response).to have_http_status(:ok)
      pending = json_response.dig('data', 'round_collaborations').find { |item| item['id'] == collaboration.id }
      expect(pending['agreement_signed']).to be(false)
      expect(pending['agreement_confirmations']).to have_key(moderator.id)
    end
  end
end
