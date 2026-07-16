# frozen_string_literal: true

module Web
  class CalculatorController < InertiaController
    def index
      available_partners = partners_scope
      initiator = pick_partner(available_partners, params[:initiator_id], available_partners.first)
      target_pool = available_partners.where.not(id: initiator&.id)
      target = pick_partner(target_pool, params[:target_id], target_pool.first)

      render inertia: {
        partner_options: available_partners.limit(24).map { |partner| partner_option_payload(partner) },
        selection: {
          initiator_id: initiator&.id,
          target_id: target&.id
        },
        initiator: initiator && partner_summary_payload(initiator),
        target: target && partner_summary_payload(target),
        compatibility: initiator && target ? compatibility_payload(CompatibilityCalculatorService.call(initiator, target)) : nil,
        roi: initiator && target ? roi_payload(RoiCalculatorService.call(initiator, target)) : nil,
        onboarding_steps: onboarding_steps
      }
    end

    private

    def partners_scope
      Partner.verified.active.includes(:niches, :locations, :services, :partner_kpis).order(rating: :desc, updated_at: :desc)
    end

    def pick_partner(scope, partner_id, fallback)
      return fallback if partner_id.blank?

      scope.find_by(id: partner_id) || fallback
    end

    def partner_option_payload(partner)
      {
        id: partner.id,
        label: partner.company_name,
        level: level_label(partner.level),
        niche: partner.primary_niche&.name || partner.niches.first&.name || 'Без ниши',
        geo: partner.primary_location&.name || partner.locations.first&.name || 'Без гео'
      }
    end

    def partner_summary_payload(partner)
      {
        id: partner.id,
        company_name: partner.company_name,
        level: level_label(partner.level),
        niche: partner.primary_niche&.name || partner.niches.first&.name || 'Без ниши',
        geo: partner.primary_location&.name || partner.locations.first&.name || 'Без гео',
        budget: money(partner.collaboration_budget),
        services: partner.services.active.limit(3).map do |service|
          {
            name: service.name,
            price_range: service.price_range || '—'
          }
        end,
        kpi: kpi_payload(partner.current_kpi),
        verified: partner.verified?
      }
    end

    def compatibility_payload(result)
      {
        score: rounded_decimal(result[:score], precision: 4),
        percentage: rounded_decimal(result[:percentage]),
        details: rounded_details(result[:details]),
        recommendation: result[:recommendation],
        weights_used: result[:weights_used]
      }
    end

    def roi_payload(result)
      {
        roi: result[:roi],
        projected_revenue: money(result[:projected_revenue]),
        total_cost: money(result[:total_cost]),
        net_profit: money(result[:net_profit]),
        recommendation: result[:recommendation],
        payback_estimate: result[:payback_estimate],
        details: result[:details]
      }
    end

    def onboarding_steps
      [
        {
          title: 'Заполнить профиль',
          text: 'Компания, сайт, ИНН, контакты и базовые KPI собираются в одном месте.'
        },
        {
          title: 'Согласовать верификацию',
          text: 'Модерация открывает доступ к контактам и повышает надёжность карточки.'
        },
        {
          title: 'Получить расчёт',
          text: 'Backend считает compatibility и ROI без дублирования логики на клиенте.'
        }
      ]
    end

    def kpi_payload(kpi)
      return nil unless kpi

      {
        average_check: kpi.average_check ? money(kpi.average_check) : '—',
        nps_score: kpi.nps_score ? kpi.nps_score.to_s : '—',
        deal_cycle_days: kpi.deal_cycle_days ? "#{kpi.deal_cycle_days} дн." : '—',
        monthly_clients: kpi.monthly_clients ? kpi.monthly_clients.to_s : '—'
      }
    end

    def level_label(value)
      labels = {
        'local' => 'Локальный',
        'city' => 'Городской',
        'federal' => 'Федеральный',
        'global' => 'Глобальный'
      }

      labels[value.to_s] || value.to_s.humanize
    end

    def money(value)
      return '—' if value.blank?

      ActionController::Base.helpers.number_to_currency(value, unit: '₽', precision: 0, delimiter: ' ', format: '%n %u')
    end

    def rounded_details(details)
      details.to_h.transform_values { |value| rounded_decimal(value) }
    end

    def rounded_decimal(value, precision: 2)
      return value unless value.respond_to?(:round)

      value.round(precision).to_f
    end
  end
end
