# frozen_string_literal: true

class GameSessionSerializer < BaseSerializer
  protected

  def serialize(session)
    {
      id: session.id,
      name: session.name,
      status: session.status,
      join_code: session.join_code,
      current_round: session.current_round,
      max_rounds: session.max_rounds,
      max_participants: session.max_participants,
      participants_count: session.game_participants.count,
      started_at: date(session.started_at),
      finished_at: date(session.finished_at),
      moderator: session.moderator ? { id: session.moderator.id, company_name: session.moderator.company_name } : nil
    }.tap do |hash|
      if include?(:include_participants)
        hash[:participants] = session.game_participants.by_turn_order.map { |p| participant_data(p) }
        hash[:current_turn] = current_turn_data(session)
      end
    end
  end

  private

  def participant_data(participant)
    {
      id: participant.id,
      partner: {
        id: participant.partner.id,
        company_name: participant.partner.company_name
      },
      position: participant.position,
      level: participant.current_level,
      chips: participant.chips,
      turn_order: participant.turn_order,
      is_current_turn: participant.is_current_turn
    }
  end

  def current_turn_data(session)
    participant = session.current_participant
    return nil unless participant

    {
      partner_id: participant.partner_id,
      company_name: participant.partner.company_name,
      position: participant.position,
      level: participant.current_level
    }
  end
end
