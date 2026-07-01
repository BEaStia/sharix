# frozen_string_literal: true

module Api
  module V1
    # Контроллер для расчетов совместимости и ROI
    class CalculatorController < BaseController
      # POST /api/v1/calculator/compatibility
      # Расчет совместимости между двумя партнерами
      def compatibility
        partner1 = find_partner(params[:partner1_id])
        partner2 = find_partner(params[:partner2_id])

        result = CompatibilityCalculatorService.call(partner1, partner2)

        render json: {
          data: {
            partner1: partner_summary(partner1),
            partner2: partner_summary(partner2),
            compatibility: result
          }
        }
      end

      # POST /api/v1/calculator/roi
      # Расчет ROI потенциальной коллаборации
      def roi
        initiator = find_partner(params[:initiator_id])
        target = find_partner(params[:target_id])

        options = roi_options
        result = RoiCalculatorService.call(initiator, target, nil, options)

        render json: {
          data: {
            initiator: partner_summary(initiator),
            target: partner_summary(target),
            roi: result
          }
        }
      end

      # POST /api/v1/calculator/partner_score
      # Расчет общего скора партнера для текущего пользователя
      def partner_score
        target = find_partner(params[:partner_id])

        compatibility = CompatibilityCalculatorService.call(current_partner, target)
        roi = RoiCalculatorService.call(current_partner, target)

        # Итоговый скор
        total_score = calculate_total_score(compatibility[:score], roi[:roi], target)

        render json: {
          data: {
            partner: partner_summary(target),
            total_score: total_score,
            compatibility: compatibility,
            roi: roi,
            recommendation: generate_recommendation(total_score)
          }
        }
      end

      private

      def find_partner(id)
        id ||= current_partner.id
        Partner.find(id)
      end

      def roi_options
        {
          marketing_budget: params[:marketing_budget]&.to_f,
          operational_costs: params[:operational_costs]&.to_f,
          hours: params[:hours]&.to_i,
          conversion_rate: params[:conversion_rate]&.to_f
        }.compact
      end

      def calculate_total_score(compatibility_score, roi_value, partner)
        # Нормализуем ROI (0-1 шкала)
        normalized_roi = [roi_value / 200.0, 1.0].min

        # Надежность
        reliability = calculate_reliability(partner)

        # Активность
        activity = calculate_activity(partner)

        # Итоговый скор по весам
        ((compatibility_score * 0.4) +
          (normalized_roi * 0.3) +
          (reliability * 0.2) +
          (activity * 0.1)).round(4).to_f
      end

      def calculate_reliability(partner)
        score = 0.0
        score += 0.2 if partner.verified?

        if partner.total_collaborations_count.positive?
          score += (partner.completed_collaborations_count.to_f / partner.total_collaborations_count) * 0.3
        else
          score += 0.15
        end

        kpi = partner.current_kpi
        score += (kpi.nps_score / 100.0 * 0.25) if kpi&.nps_score
        score += (partner.rating / 5.0 * 0.25)

        score
      end

      def calculate_activity(partner)
        score = 0.0

        if partner.current_sign_in_at
          days_since = (Time.current - partner.current_sign_in_at).to_i / 86_400
          score += [1.0 - (days_since / 30.0), 0].max * 0.4
        end

        quests = partner.partner_quests.status_completed.count
        score += [quests / 10.0, 1.0].min * 0.3

        proposals = partner.initiated_collaborations.count
        score += [proposals / 5.0, 1.0].min * 0.3

        score
      end

      def generate_recommendation(score)
        case score
        when 0.8..1.0
          { level: 'excellent', message: 'Идеальный партнер для коллаборации!', priority: 1 }
        when 0.6...0.8
          { level: 'good', message: 'Отличный кандидат для сотрудничества', priority: 2 }
        when 0.4...0.6
          { level: 'moderate', message: 'Стоит рассмотреть для коллаборации', priority: 3 }
        when 0.2...0.4
          { level: 'low', message: 'Требуется креативный подход', priority: 4 }
        else
          { level: 'minimal', message: 'Низкий потенциал, возможна неочевидная синергия', priority: 5 }
        end
      end

      def partner_summary(partner)
        {
          id: partner.id,
          company_name: partner.company_name,
          level: partner.level,
          niches: partner.niches.pluck(:name)
        }
      end
    end
  end
end
