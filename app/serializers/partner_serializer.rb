# frozen_string_literal: true

class PartnerSerializer < BaseSerializer
  protected

  def serialize(partner)
    {
      id: partner.id,
      company_name: partner.company_name,
      website: partner.website,
      description: partner.description,
      level: partner.level,
      partner_type: partner.partner_type,
      collaboration_budget: money(partner.collaboration_budget),
      verified: partner.verified,
      rating: partner.rating,
      chips_count: partner.chips_count,
      niches: partner.niches.pluck(:name),
      locations: partner.locations.pluck(:name),
      success_rate: percentage(partner.collaboration_success_rate)
    }.tap do |hash|
      hash[:services] = ServiceSerializer.render(partner.services) if include?(:include_services)
      hash[:kpi] = KpiSerializer.one(partner.current_kpi) if include?(:include_kpi) && partner.current_kpi
      hash[:stats] = partner_stats(partner) if include?(:include_stats)
    end
  end

  private

  def partner_stats(partner)
    {
      total_collaborations: partner.total_collaborations_count,
      completed_collaborations: partner.completed_collaborations_count,
      active_quests: partner.partner_quests.active.count
    }
  end
end
