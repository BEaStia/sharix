# frozen_string_literal: true

module Web
  class PartnersController < InertiaController
    def index
      partners = filtered_partners
      paginated_partners = partners.page(page).per(per_page)

      render inertia: {
        partners: paginated_partners.map { |partner| partner_card_payload(partner) },
        filters: filter_options,
        active_filters: active_filters,
        meta: pagination_meta(paginated_partners),
        empty_state: empty_state_payload
      }
    end

    def show
      partner = Partner.verified.active
                       .includes(:niches, :locations, :services, :partner_kpis)
                       .find(params[:id])

      matches = PartnerMatcherService.call(partner, limit: 3)
      roi_preview = matches[:matches].first ? RoiCalculatorService.call(partner, matches[:matches].first[:partner]) : nil

      render inertia: {
        partner: partner_detail_payload(partner),
        top_matches: matches[:matches].map { |match| match_payload(match) },
        compatibility_hint: matches[:matches].first&.dig(:compatibility) && compatibility_payload(matches[:matches].first[:compatibility]),
        roi_preview: roi_preview && roi_payload(roi_preview),
        contact_policy: contact_policy_payload(partner)
      }
    end

    private

    def filtered_partners
      partners = Partner.verified.active.includes(:niches, :locations, :services, :partner_kpis)
      partners = partners.where('company_name ILIKE :q OR description ILIKE :q', q: like_query) if params[:q].present?
      partners = partners.in_niches(params[:niche_ids]) if params[:niche_ids].present?
      partners = partners.in_locations(params[:location_ids]) if params[:location_ids].present?
      partners = partners.by_level(params[:level]) if params[:level].present?
      partners = partners.where('collaboration_budget >= ?', budget_min) if params[:budget_min].present?
      partners = partners.where('collaboration_budget <= ?', budget_max) if params[:budget_max].present?

      partners.order(rating: :desc, updated_at: :desc)
    end

    def partner_card_payload(partner)
      {
        id: partner.id,
        company_name: partner.company_name,
        level: partner.level,
        level_label: level_label(partner.level),
        niche: partner.primary_niche&.name || partner.niches.first&.name || 'Без ниши',
        geo: partner.primary_location&.name || partner.locations.first&.name || 'Без гео',
        budget: money(partner.collaboration_budget),
        rating: partner.rating.to_f,
        verified: partner.verified,
        contact_policy: contact_policy_payload(partner),
        services: partner.services.active.limit(3).map do |service|
          {
            name: service.name,
            price_range: service.price_range || '—'
          }
        end,
        kpi: kpi_payload(partner.current_kpi)
      }
    end

    def partner_detail_payload(partner)
      partner_card_payload(partner).merge(
        website: partner.website.presence || '—',
        description: partner.description.presence || 'Описание не добавлено',
        partner_type: partner.partner_type,
        collaboration_budget: money(partner.collaboration_budget),
        contact_email: visible_contact(partner.contact_email, partner),
        contact_phone: visible_contact(partner.contact_phone, partner),
        telegram_username: visible_contact(partner.telegram_username, partner),
        chips_count: partner.chips_count,
        collaboration_success_rate: "#{partner.collaboration_success_rate}%",
        niches: partner.niches.order(:name).pluck(:name),
        locations: partner.locations.order(:name).pluck(:name),
        services: partner.services.active.map do |service|
          {
            id: service.id,
            name: service.name,
            price_range: service.price_range || '—',
            duration_days: service.duration_days ? "#{service.duration_days} дн." : '—'
          }
        end,
        current_kpi: kpi_payload(partner.current_kpi)
      )
    end

    def match_payload(match)
      {
        partner: partner_card_payload(match[:partner]),
        total_score: rounded_decimal(match[:total_score], precision: 4),
        compatibility: compatibility_payload(match[:compatibility]),
        roi: match[:roi],
        recommendation: match[:recommendation]
      }
    end

    def compatibility_payload(result)
      return nil unless result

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

    def filter_options
      {
        niches: Niche.order(:name).pluck(:id, :name),
        locations: Location.order(:name).pluck(:id, :name),
        levels: Partner.levels.keys.map { |key| [level_label(key), key] }
      }
    end

    def active_filters
      {
        q: params[:q].to_s,
        niche_ids: Array(params[:niche_ids]).reject(&:blank?),
        location_ids: Array(params[:location_ids]).reject(&:blank?),
        level: params[:level].presence,
        budget_min: params[:budget_min].presence,
        budget_max: params[:budget_max].presence,
        page: page
      }
    end

    def empty_state_payload
      {
        title: 'Партнёров по фильтрам не найдено',
        text: 'Сбросьте фильтры или расширьте бюджетный диапазон, чтобы увидеть больше совпадений.'
      }
    end

    def contact_policy_payload(partner)
      if partner.verified?
        {
          status: 'open',
          title: 'Контакты открыты',
          text: 'Проверенный партнёр, контакты доступны в web-интерфейсе.'
        }
      else
        {
          status: 'closed',
          title: 'Контакты скрыты',
          text: 'Пока партнёр не прошёл верификацию, контакты показываем только модератору.'
        }
      end
    end

    def visible_contact(value, partner)
      return value.presence if partner.verified?
      return '••••••••••' if value.present?

      '—'
    end

    def kpi_payload(kpi)
      return nil unless kpi

      {
        average_check: kpi.average_check ? money(kpi.average_check) : '—',
        nps_score: kpi.nps_score ? kpi.nps_score.to_s : '—',
        deal_cycle_days: kpi.deal_cycle_days ? "#{kpi.deal_cycle_days} дн." : '—',
        monthly_clients: kpi.monthly_clients ? kpi.monthly_clients.to_s : '—',
        conversion_rate: kpi.conversion_rate ? "#{kpi.conversion_rate}%" : '—'
      }
    end

    def pagination_meta(collection)
      {
        current_page: collection.current_page,
        total_pages: collection.total_pages,
        total_count: collection.total_count,
        per_page: collection.limit_value
      }
    end

    def budget_min
      params[:budget_min].presence&.to_i || 0
    end

    def budget_max
      params[:budget_max].presence&.to_i
    end

    def like_query
      "%#{ActiveRecord::Base.sanitize_sql_like(params[:q].to_s)}%"
    end

    def page
      params[:page].presence || 1
    end

    def per_page
      [[params[:per_page].to_i, 1].max, 24].min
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
