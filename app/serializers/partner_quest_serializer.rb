# frozen_string_literal: true

class PartnerQuestSerializer < BaseSerializer
  protected

  def serialize(pq)
    {
      id: pq.id,
      status: pq.status,
      started_at: date(pq.started_at),
      completed_at: date(pq.completed_at),
      expires_at: date(pq.expires_at),
      time_remaining: pq.time_remaining,
      submission: pq.submission,
      quest: QuestSerializer.one(pq.quest),
      assigned_card: pq.assigned_card ? CardSerializer.one(pq.assigned_card) : nil,
      assigned_partner: pq.assigned_partner ? partner_brief(pq.assigned_partner) : nil
    }
  end

  private

  def partner_brief(partner)
    {
      id: partner.id,
      company_name: partner.company_name,
      level: partner.level
    }
  end
end
