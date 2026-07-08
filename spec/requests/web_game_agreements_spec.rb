# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Web::Game agreements' do
  let(:moderator) { create(:partner, :complete, company_name: 'Moderator Studio') }
  let(:joiner) { create(:partner, :complete, company_name: 'Guest Studio', rating: 4.2) }

  describe 'POST /game/:id/sign_agreement' do
    let!(:session) do
      game_session = create(:game_session, moderator: moderator)
      game_session.add_participant(moderator)
      game_session.add_participant(joiner)
      game_session.update!(status: :finished, current_round: 1, is_final_round: true, finished_at: Time.current)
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

    it 'requires both parties to confirm before the agreement is signed and awards bonus chips once' do
      post "/game/#{session.id}/sign_agreement", params: {
        partner_id: moderator.id,
        collaboration_id: collaboration.id,
        agreement_text: 'We agree to run the pilot and exchange leads.'
      }

      expect(response).to redirect_to("/game/#{session.id}?partner_id=#{moderator.id}")
      expect(collaboration.reload.agreement_signed).to be(false)
      expect(collaboration.agreement_text).to eq('We agree to run the pilot and exchange leads.')
      expect(collaboration.agreement_confirmed_by?(moderator)).to be(true)
      expect(session.game_participants.find_by(partner: moderator).chips).to eq(0)

      post "/game/#{session.id}/sign_agreement", params: {
        partner_id: joiner.id,
        collaboration_id: collaboration.id,
        agreement_text: 'We agree to run the pilot and exchange leads.'
      }

      expect(response).to redirect_to("/game/#{session.id}?partner_id=#{joiner.id}")
      expect(collaboration.reload.agreement_signed).to be(true)
      expect(collaboration.agreement_text).to eq('We agree to run the pilot and exchange leads.')
      expect(collaboration.agreement_confirmed_by?(joiner)).to be(true)
      expect(session.game_participants.find_by(partner: moderator).chips).to eq(2)
      expect(session.game_participants.find_by(partner: joiner).chips).to eq(2)
    end

    it 'keeps a first-side confirmation visible in the room snapshot before full signing' do
      post "/game/#{session.id}/sign_agreement", params: {
        partner_id: moderator.id,
        collaboration_id: collaboration.id,
        agreement_text: 'We agree to run the pilot and exchange leads.'
      }

      get "/game/#{session.id}", params: { partner_id: moderator.id }

      pending = inertia.props['room']['round_collaborations'].find { |item| item['id'] == collaboration.id }
      expect(pending['agreement_signed']).to be(false)
      expect(pending['agreement_confirmations']).to have_key(moderator.id)
    end
  end
end
