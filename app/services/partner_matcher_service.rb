# frozen_string_literal: true

# Сервис подбора партнеров
#
# Итоговый Score партнера:
# Partner_Score = Compatibility × 0.4 + ROI_Potential × 0.3 + Reliability × 0.2 + Activity × 0.1
#
# @example
#   result = PartnerMatcherService.call(partner, limit: 10)
#   result[:matches] # => [{ partner: Partner, score: 0.85, ... }, ...]
#
class PartnerMatcherService < ApplicationService
  SCORE_WEIGHTS = {
    compatibility: 0.4,
    roi_potential: 0.3,
    reliability: 0.2,
    activity: 0.1
  }.freeze

  def initialize(partner, options = {})
    @partner = partner
    @options = options
    @limit = options[:limit] || 20
    @filters = options[:filters] || {}
  end

  def call
    candidates = find_candidates
    scored_matches = score_candidates(candidates)
    sorted_matches = sorted_matches(scored_matches)

    {
      matches: sorted_matches.first(@limit),
      total_candidates: candidates.count,
      filters_applied: @filters,
      weights_used: SCORE_WEIGHTS
    }
  end

  private

  def find_candidates
    candidates = Partner.verified.active.where.not(id: @partner.id)

    # Применяем фильтры
    candidates = apply_niche_filter(candidates)
    candidates = apply_geo_filter(candidates)
    candidates = apply_budget_filter(candidates)
    candidates = apply_level_filter(candidates)

    candidates
  end

  def apply_niche_filter(candidates)
    return candidates unless @filters[:niche_ids].present?

    candidates.in_niches(@filters[:niche_ids])
  end

  def apply_geo_filter(candidates)
    return candidates unless @filters[:location_ids].present?

    candidates.in_locations(@filters[:location_ids])
  end

  def apply_budget_filter(candidates)
    return candidates unless @filters[:budget_min] || @filters[:budget_max]

    min = @filters[:budget_min] || 0
    max = @filters[:budget_max] || Float::INFINITY

    candidates.where(collaboration_budget: min..max)
  end

  def apply_level_filter(candidates)
    return candidates unless @filters[:levels].present?

    candidates.where(level: @filters[:levels])
  end

  def score_candidates(candidates)
    candidates.map do |candidate|
      compatibility_result = CompatibilityCalculatorService.call(@partner, candidate)
      roi_result = RoiCalculatorService.call(@partner, candidate)

      reliability_score = calculate_reliability(candidate)
      activity_score = calculate_activity(candidate)

      # Нормализуем ROI для score (0-1 шкала, где 100% ROI = 0.5, 200% = 1.0)
      normalized_roi = [roi_result[:roi] / 200.0, 1.0].min

      total_score = (compatibility_result[:score] * SCORE_WEIGHTS[:compatibility]) +
                    (normalized_roi * SCORE_WEIGHTS[:roi_potential]) +
                    (reliability_score * SCORE_WEIGHTS[:reliability]) +
                    (activity_score * SCORE_WEIGHTS[:activity])

      {
        partner: candidate,
        total_score: total_score.round(4),
        compatibility: {
          score: compatibility_result[:score],
          details: compatibility_result[:details],
          recommendation: compatibility_result[:recommendation]
        },
        roi: {
          value: roi_result[:roi],
          projected_revenue: roi_result[:projected_revenue],
          recommendation: roi_result[:recommendation]
        },
        reliability: {
          score: reliability_score,
          details: reliability_details(candidate)
        },
        activity: {
          score: activity_score,
          details: activity_details(candidate)
        }
      }
    end
  end

  def sorted_matches(matches)
    matches.sort_by { |m| -m[:total_score] }
  end

  # Надежность партнера
  def calculate_reliability(partner)
    components = []

    # Верификация: +0.2
    components << (partner.verified? ? 0.2 : 0)

    # Доля успешных коллабораций (0-0.3)
    if partner.total_collaborations_count.positive?
      success_rate = partner.completed_collaborations_count.to_f / partner.total_collaborations_count
      components << (success_rate * 0.3)
    else
      components << 0.15 # Нет истории - средний балл
    end

    # NPS нормализованный (0-0.25)
    kpi = partner.current_kpi
    if kpi&.nps_score
      components << (kpi.nps_score / 100.0 * 0.25)
    else
      components << 0.125
    end

    # Рейтинг нормализованный (0-0.25)
    components << (partner.rating / 5.0 * 0.25)

    components.sum
  end

  def reliability_details(partner)
    kpi = partner.current_kpi
    {
      verified: partner.verified?,
      success_rate: partner.collaboration_success_rate,
      nps_score: kpi&.nps_score,
      rating: partner.rating,
      total_collaborations: partner.total_collaborations_count
    }
  end

  # Активность на платформе
  def calculate_activity(partner)
    components = []

    # Частота входов за последние 30 дней (0-0.4)
    days_since_login = partner.current_sign_in_at ? (Time.current - partner.current_sign_in_at).to_i / 86_400 : 30
    login_score = [1.0 - (days_since_login / 30.0), 0].max
    components << (login_score * 0.4)

    # Выполненные квесты (0-0.3)
    quests_completed = partner.partner_quests.status_completed.count
    quest_score = [quests_completed / 10.0, 1.0].min
    components << (quest_score * 0.3)

    # Отправленные предложения (0-0.3)
    proposals_sent = partner.initiated_collaborations.count
    proposal_score = [proposals_sent / 5.0, 1.0].min
    components << (proposal_score * 0.3)

    components.sum
  end

  def activity_details(partner)
    {
      last_login: partner.current_sign_in_at,
      login_count: partner.sign_in_count,
      quests_completed: partner.partner_quests.status_completed.count,
      collaborations_initiated: partner.initiated_collaborations.count
    }
  end
end
