# frozen_string_literal: true

require 'rails_helper'

RSpec.describe GameEngineService do
  describe 'game rule constants' do
    it 'keeps the board special-cell matrix aligned with the digital rules' do
      expect(described_class::SPECIAL_CELLS.size).to eq(12)
      expect(described_class::SPECIAL_CELLS.keys).to all(be_between(1, 40))
      expect(described_class::SPECIAL_CELLS.values).to include(
        :neighbor_left,
        :neighbor_right,
        :moderator_choice,
        :team_collab,
        :wildcard,
        :swap_card
      )
    end

    it 'uses five minutes by default and special limits for challenge and team collaboration' do
      expect(described_class::TIME_LIMITS).to include(
        default: 5.minutes.to_i,
        challenge: 2.minutes.to_i,
        team_collab: 7.minutes.to_i
      )
    end
  end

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

    it 'serializes vote completion on the game session' do
      moderator = create(:partner, :complete, company_name: 'Moderator Studio')
      joiner = create(:partner, :complete, company_name: 'Guest Studio')
      session = create(:game_session, moderator: moderator)
      session.add_participant(moderator)
      session.add_participant(joiner)
      session.update!(status: :voting, current_round: 1)
      collaboration = create(:collaboration, :proposed, :with_hypotheses, :in_game, game_session: session, initiator: joiner, target: moderator, round: 1)

      expect(session).to receive(:with_lock).and_call_original

      described_class.new(session, moderator).vote!(collaboration_id: collaboration.id)
    end

    it 'awards exactly one chip per valid vote without an extra round-winner bonus' do
      moderator = create(:partner, :complete, company_name: 'Moderator Studio')
      joiner = create(:partner, :complete, company_name: 'Guest Studio')
      observer = create(:partner, :complete, company_name: 'Observer Studio')
      session = create(:game_session, moderator: moderator)
      session.add_participant(moderator)
      session.add_participant(joiner)
      session.add_participant(observer)
      session.update!(status: :voting, current_round: 1)

      moderator_collaboration = create(:collaboration, :proposed, :with_hypotheses, :in_game, game_session: session, initiator: moderator, target: joiner, round: 1)
      joiner_collaboration = create(:collaboration, :proposed, :with_hypotheses, :in_game, game_session: session, initiator: joiner, target: moderator, round: 1)

      described_class.new(session, joiner).vote!(collaboration_id: moderator_collaboration.id)
      described_class.new(session, observer).vote!(collaboration_id: moderator_collaboration.id)
      described_class.new(session, moderator).vote!(collaboration_id: joiner_collaboration.id)

      expect(session.game_participants.find_by(partner: moderator).chips).to eq(2)
      expect(session.game_participants.find_by(partner: joiner).chips).to eq(1)
      expect(moderator.reload.chips_count).to eq(2)
      expect(joiner.reload.chips_count).to eq(1)
      expect(session.reload.current_round).to eq(2)
    end

    it 'raises a game error instead of leaking validation errors for own-collaboration votes' do
      moderator = create(:partner, :complete, company_name: 'Moderator Studio')
      joiner = create(:partner, :complete, company_name: 'Guest Studio')
      session = create(:game_session, moderator: moderator)
      session.add_participant(moderator)
      session.add_participant(joiner)
      session.update!(status: :voting, current_round: 1)
      collaboration = create(:collaboration, :proposed, :with_hypotheses, :in_game, game_session: session, initiator: moderator, target: joiner, round: 1)

      expect do
        described_class.new(session, moderator).vote!(collaboration_id: collaboration.id)
      end.to raise_error(GameEngineService::GameError, 'Нельзя голосовать за свою коллаборацию')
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

    it 'requires the initiator and target to be room participants' do
      moderator = create(:partner, :complete, company_name: 'Moderator Studio')
      joiner = create(:partner, :complete, company_name: 'Guest Studio')
      outsider = create(:partner, :complete, company_name: 'Outsider Studio')
      session = create(:game_session, moderator: moderator)
      session.add_participant(moderator)
      session.add_participant(joiner)
      session.update!(status: :finished, is_final_round: true, finished_at: Time.current)

      expect do
        described_class.new(session, outsider).propose_final_collaboration!(
          target_partner_id: joiner.id,
          title: 'Outsider proposal',
          description: 'Should fail'
        )
      end.to raise_error(GameEngineService::GameError, 'Вы не участник этой комнаты')

      expect do
        described_class.new(session, moderator).propose_final_collaboration!(
          target_partner_id: outsider.id,
          title: 'Outsider target',
          description: 'Should fail'
        )
      end.to raise_error(GameEngineService::GameError, 'Партнёр не участвует в этой комнате')
    end
  end

  describe '#sign_agreement!' do
    it 'requires both final collaboration participants to confirm before the agreement is signed' do
      moderator = create(:partner, :complete, company_name: 'Moderator Studio')
      joiner = create(:partner, :complete, company_name: 'Guest Studio')
      session = create(:game_session, moderator: moderator)
      session.add_participant(moderator)
      session.add_participant(joiner)
      session.update!(status: :finished, is_final_round: true, finished_at: Time.current)
      collaboration = create(:collaboration, :proposed, :with_hypotheses, :in_game, game_session: session, initiator: moderator, target: joiner, round: 1)

      first_confirmation = described_class.new(session, moderator).sign_agreement!(
        collaboration_id: collaboration.id,
        agreement_text: 'Run a two-week pilot and exchange qualified leads.'
      )

      expect(first_confirmation[:fully_signed]).to be(false)
      expect(first_confirmation[:bonus_chips]).to eq(0)
      expect(collaboration.reload.agreement_signed).to be(false)
      expect(collaboration.agreement_confirmed_by?(moderator)).to be(true)
      expect(session.game_participants.find_by(partner: moderator).chips).to eq(0)

      second_confirmation = described_class.new(session, joiner).sign_agreement!(
        collaboration_id: collaboration.id,
        agreement_text: 'Run a two-week pilot and exchange qualified leads.'
      )

      expect(second_confirmation[:fully_signed]).to be(true)
      expect(second_confirmation[:bonus_chips]).to eq(2)
      expect(collaboration.reload.agreement_signed).to be(true)
      expect(collaboration.agreement_confirmed_by?(joiner)).to be(true)
      expect(session.game_participants.find_by(partner: moderator).chips).to eq(2)
      expect(session.game_participants.find_by(partner: joiner).chips).to eq(2)
    end

    it 'rejects signing a collaboration from another room' do
      moderator = create(:partner, :complete, company_name: 'Moderator Studio')
      joiner = create(:partner, :complete, company_name: 'Guest Studio')
      session = create(:game_session, moderator: moderator)
      other_session = create(:game_session, moderator: moderator)
      session.add_participant(moderator)
      session.add_participant(joiner)
      other_session.add_participant(moderator)
      other_session.add_participant(joiner)
      session.update!(status: :finished, is_final_round: true, finished_at: Time.current)
      other_session.update!(status: :finished, is_final_round: true, finished_at: Time.current)
      other_collaboration = create(:collaboration, :proposed, :with_hypotheses, :in_game, game_session: other_session, initiator: moderator, target: joiner, round: 1)

      expect do
        described_class.new(session, moderator).sign_agreement!(
          collaboration_id: other_collaboration.id,
          agreement_text: 'Wrong room'
        )
      end.to raise_error(GameEngineService::GameError, 'Коллаборация не найдена в этой комнате')
    end

    it 'does not mutate agreement text or award extra chips after the agreement is fully signed' do
      moderator = create(:partner, :complete, company_name: 'Moderator Studio')
      joiner = create(:partner, :complete, company_name: 'Guest Studio')
      session = create(:game_session, moderator: moderator)
      session.add_participant(moderator)
      session.add_participant(joiner)
      session.update!(status: :finished, is_final_round: true, finished_at: Time.current)
      collaboration = create(:collaboration, :proposed, :with_hypotheses, :in_game, game_session: session, initiator: moderator, target: joiner, round: 1)

      described_class.new(session, moderator).sign_agreement!(
        collaboration_id: collaboration.id,
        agreement_text: 'Original agreement'
      )
      described_class.new(session, joiner).sign_agreement!(
        collaboration_id: collaboration.id,
        agreement_text: 'Original agreement'
      )

      expect do
        result = described_class.new(session, moderator).sign_agreement!(
          collaboration_id: collaboration.id,
          agreement_text: 'Changed after signing'
        )
        expect(result[:bonus_chips]).to eq(0)
      end.not_to(change { session.game_participants.sum(:chips) })
      expect(collaboration.reload.agreement_text).to eq('Original agreement')
    end
  end
end
