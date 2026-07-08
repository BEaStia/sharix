# frozen_string_literal: true

class GameRoomSnapshot < ApplicationService
  def initialize(game_session)
    @game_session = game_session
  end

  def call
    engine = GameEngineService.new(@game_session)
    state = engine.call

    {
      id: @game_session.id,
      name: @game_session.name,
      status: @game_session.status,
      phase: phase_state,
      join_code: @game_session.join_code,
      participants_count: @game_session.game_participants.count,
      max_participants: @game_session.max_participants,
      blocked_partner_ids: @game_session.blocked_partner_ids,
      current_round: @game_session.current_round,
      max_rounds: @game_session.max_rounds,
      started_at: @game_session.started_at,
      finished_at: @game_session.finished_at,
      moderator: @game_session.moderator && {
        id: @game_session.moderator.id,
        company_name: @game_session.moderator.company_name
      },
      state: state[:session].merge(
        started_at: @game_session.started_at,
        finished_at: @game_session.finished_at
      ),
      participants: state[:participants],
      current_turn: state[:current_turn],
      leaderboard: state[:leaderboard],
      special_cells: state[:special_cells],
      round_collaborations: @game_session.round_collaborations.map { |collaboration| collaboration_payload(collaboration) },
      signed_agreements: @game_session.signed_agreements.map { |collaboration| agreement_payload(collaboration) }
    }
  end

  private

  def phase_state
    return 'final' if @game_session.is_final_round?

    @game_session.status
  end

  def collaboration_payload(collaboration)
    {
      id: collaboration.id,
      title: collaboration.title,
      description: collaboration.description,
      initiator: collaboration.initiator && {
        id: collaboration.initiator.id,
        company_name: collaboration.initiator.company_name
      },
      target: collaboration.target && {
        id: collaboration.target.id,
        company_name: collaboration.target.company_name
      },
      votes_count: collaboration.votes_count,
      estimated_roi: collaboration.estimated_roi,
      agreement_signed: collaboration.agreement_signed,
      agreement_confirmations: collaboration.agreement_confirmations
    }
  end

  def agreement_payload(collaboration)
    collaboration_payload(collaboration).merge(
      agreement_text: collaboration.agreement_text,
      agreement_signed: collaboration.agreement_signed,
      agreement_confirmations: collaboration.agreement_confirmations,
      agreement_signed_at: collaboration.agreement_signed_at
    )
  end
end
