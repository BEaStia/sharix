# frozen_string_literal: true

module Web
  class HomeController < InertiaController
    def index
      partners = featured_partners
      cards = partners.any? ? partners.map { |partner| partner_payload(partner) } : fallback_partner_cards

      render inertia: {
        stats: platform_stats,
        hero_partner: partner_payload(partners.first),
        partner_cards: cards,
        game_cards: game_cards,
        footer_note: 'Telegram bot использует тот же backend для onboarding и проверки профиля.'
      }
    end

    private

    def platform_stats
      [
        { label: 'Партнёров в базе', value: Partner.verified.active.count.to_s },
        { label: 'Ниш и специализаций', value: Niche.count.to_s },
        { label: 'Готовых квестов', value: Quest.count.to_s }
      ]
    end

    def featured_partners
      Partner.verified.active
             .includes(:niches, :locations, :services, :partner_kpis)
             .order(rating: :desc, updated_at: :desc)
             .limit(3)
    end

    def partner_payload(partner)
      return fallback_partner_payload if partner.blank?

      {
        id: partner.id,
        company_name: partner.company_name,
        niche: partner.primary_niche&.name || partner.niches.first&.name || 'Без ниши',
        geo: partner.primary_location&.name || partner.locations.first&.name || 'Без гео',
        budget: money(partner.collaboration_budget),
        level: partner.level,
        rating: partner.rating.to_f,
        verified: partner.verified,
        services: partner.services.active.limit(2).map do |service|
          {
            name: service.name,
            price_range: service.price_range
          }
        end,
        kpi: kpi_payload(partner.current_kpi),
        contact_policy: partner.verified ? 'Контакты открываются по правилам доступа' : 'Нужна верификация'
      }
    end

    def fallback_partner_payload
      {
        company_name: 'Партнёр для коллаборации',
        niche: 'Маркетинг',
        geo: 'Москва',
        budget: '150 000 ₽',
        level: 'city',
        rating: 4.8,
        verified: true,
        services: [
          { name: 'Запуск кросс-промо', price_range: '50 000 - 120 000 ₽' },
          { name: 'Контент-кампания', price_range: '30 000 - 80 000 ₽' }
        ],
        kpi: {
          average_check: '45 000 ₽',
          nps_score: '78',
          deal_cycle_days: '21 дн.'
        },
        contact_policy: 'Контакты открываются по правилам доступа'
      }
    end

    def fallback_partner_cards
      [
        fallback_partner_payload,
        fallback_partner_payload.merge(company_name: 'Альянс Креатив', niche: 'Маркетинг', geo: 'Санкт-Петербург', budget: '220 000 ₽'),
        fallback_partner_payload.merge(company_name: 'Studio Pulse', niche: 'Продакшн', geo: 'Казань', budget: '90 000 ₽')
      ]
    end

    def kpi_payload(kpi)
      return fallback_partner_payload[:kpi] unless kpi

      {
        average_check: kpi.average_check ? money(kpi.average_check) : '—',
        nps_score: kpi.nps_score ? kpi.nps_score.to_s : '—',
        deal_cycle_days: kpi.deal_cycle_days ? "#{kpi.deal_cycle_days} дн." : '—'
      }
    end

    def game_cards
      [
        {
          title: 'КоллабХ',
          text: 'Игровая механика с карточками, уровнями, фишками и таймером на идею.'
        },
        {
          title: 'Квесты',
          text: 'Реальные бизнес-задания, которые запускают знакомство и синергию.'
        },
        {
          title: 'Фишки',
          text: 'Голосование, переходы по уровням и финальные договорённости на бумаге.'
        }
      ]
    end

    def money(value)
      ActionController::Base.helpers.number_to_currency(value, unit: '₽', precision: 0, delimiter: ' ', format: '%n %u')
    end
  end
end
