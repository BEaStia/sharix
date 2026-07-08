# frozen_string_literal: true

require 'rails_helper'

RSpec.describe GameEngineService do
  describe '#call' do
    it 'exposes timer metadata for special turn cells' do
      freeze_time do
        moderator = create(:partner, :complete, company_name: 'Moderator Studio')
        joiner = create(:partner, :complete, company_name: 'Guest Studio')
        session = create(:game_session, moderator: moderator)
        session.add_participant(moderator)
        session.add_participant(joiner)
        session.start_game!
        session.current_participant.update!(position: 18)
        session.update!(current_turn_started_at: Time.current)

        current_partner = session.current_participant.partner
        state = described_class.new(session, current_partner).call

        expect(state[:current_turn][:time_limit_seconds]).to eq(120)
        expect(state[:current_turn][:seconds_left]).to eq(120)
        expect(state[:current_turn][:turn_ends_at]).to eq(Time.current + 120)
        expect(state[:session][:current_turn_started_at]).to eq(Time.current)
        expect(state[:participants].first[:turn_order]).to eq(1)
      end
    end
  end

  describe '#roll_dice!' do
    it 'blocks expired turns' do
      freeze_time do
        moderator = create(:partner, :complete, company_name: 'Moderator Studio')
        joiner = create(:partner, :complete, company_name: 'Guest Studio')
        session = create(:game_session, moderator: moderator)
        session.add_participant(moderator)
        session.add_participant(joiner)
        session.start_game!
        session.update!(current_turn_started_at: 6.minutes.ago)

        expect do
          described_class.new(session, session.current_participant.partner).roll_dice!
        end.to raise_error(GameEngineService::GameError, 'Время хода истекло')
      end
    end
  end

  describe '#vote!' do
    it 'returns the round transition once every participant has voted' do
      moderator = create(:partner, :complete, company_name: 'Moderator Studio')
      joiner = create(:partner, :complete, company_name: 'Guest Studio')
      session = create(:game_session, moderator: moderator)
      session.add_participant(moderator)
      session.add_participant(joiner)
      session.update!(status: :voting, current_round: 1)
      moderator_collaboration = create(:collaboration, :proposed, :with_hypotheses, :in_game, game_session: session, initiator: moderator, target: joiner, round: 1)
      joiner_collaboration = create(:collaboration, :proposed, :with_hypotheses, :in_game, game_session: session, initiator: joiner, target: moderator, round: 1)

      first_vote = described_class.new(session, moderator).vote!(collaboration_id: joiner_collaboration.id)
      expect(first_vote[:round_transition]).to be_nil

      second_vote = described_class.new(session, joiner).vote!(collaboration_id: moderator_collaboration.id)

      expect(second_vote[:round_transition]).to include(status: :next_round, round: 2)
      expect(session.reload.status_active?).to be(true)
      expect(session.current_round).to eq(2)
    end
  end

  describe '#propose_final_collaboration!' do
    it 'stores the collaboration on the current round' do
      moderator = create(:partner, :complete, company_name: 'Moderator Studio')
      joiner = create(:partner, :complete, company_name: 'Guest Studio')
      session = create(:game_session, moderator: moderator)
      session.add_participant(moderator)
      session.add_participant(joiner)
      session.update!(status: :finished, is_final_round: true, finished_at: Time.current)

      collaboration = described_class.new(session, moderator).propose_final_collaboration!(
        target_partner_id: joiner.id,
        title: 'Final collab',
        description: 'Pilot launch',
        hypotheses: ['Audience overlap']
      )[:collaboration]

      expect(collaboration.round).to eq(session.current_round)
      expect(collaboration.target_id).to eq(joiner.id)
    end
  end
end
