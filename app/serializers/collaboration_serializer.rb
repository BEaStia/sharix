# frozen_string_literal: true

class CollaborationSerializer < BaseSerializer
  protected

  def serialize(collab)
    {
      id: collab.id,
      title: collab.title,
      description: collab.description,
      status: collab.status,
      hypotheses: collab.hypotheses,
      estimated_roi: percentage(collab.estimated_roi),
      actual_roi: percentage(collab.actual_roi),
      votes_count: collab.votes_count,
      round: collab.round,
      agreed_at: date(collab.agreed_at),
      completed_at: date(collab.completed_at),
      created_at: date(collab.created_at),
      initiator: partner_brief(collab.initiator),
      target: collab.target ? partner_brief(collab.target) : nil,
      card: collab.card ? card_brief(collab.card) : nil
    }.tap do |hash|
      hash[:roi_details] = collab.roi_calculation if include?(:include_roi_details)
    end
  end

  private

  def partner_brief(partner)
    {
      id: partner.id,
      company_name: partner.company_name,
      level: partner.level
    }
  end

  def card_brief(card)
    {
      id: card.id,
      name: card.name,
      level: card.level
    }
  end
end
