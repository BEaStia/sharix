# frozen_string_literal: true

class KpiSerializer < BaseSerializer
  protected

  def serialize(kpi)
    {
      id: kpi.id,
      average_check: money(kpi.average_check),
      nps_score: kpi.nps_score,
      deal_cycle_days: kpi.deal_cycle_days,
      monthly_clients: kpi.monthly_clients,
      conversion_rate: percentage(kpi.conversion_rate),
      audience_reach: kpi.audience_reach,
      recorded_at: date(kpi.recorded_at)
    }
  end
end
