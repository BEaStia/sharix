# frozen_string_literal: true

module Web
  class OnboardingController < InertiaController
    def index
      saved_draft = session[:onboarding_draft].presence
      partner = onboarding_partner
      draft = saved_draft || default_draft.merge(llm_assistance_enabled: partner&.llm_consent_at.present?)

      render inertia: {
        draft: draft,
        profile: partner && profile_payload(partner),
        options: option_payload,
        status: onboarding_status(partner, saved_draft)
      }
    end

    def save_draft
      session[:onboarding_draft] = sanitized_draft_params.to_h
      redirect_to onboarding_path, notice: 'Черновик сохранён'
    end

    def submit
      partner = build_or_update_partner

      if partner.persisted?
        session[:onboarding_partner_id] = partner.id
        session.delete(:onboarding_draft)
        redirect_to onboarding_path, notice: 'Профиль сохранён'
      else
        session[:onboarding_draft] = sanitized_draft_params.to_h
        redirect_to onboarding_path, alert: partner.errors.full_messages.to_sentence
      end
    end

    def clear
      session.delete(:onboarding_draft)
      session.delete(:onboarding_partner_id)
      redirect_to onboarding_path, notice: 'Состояние профиля сброшено'
    end

    private

    def onboarding_partner
      return @onboarding_partner if defined?(@onboarding_partner)

      @onboarding_partner =
        if session[:onboarding_partner_id].present?
          Partner.includes(:niches, :locations, :services, :partner_kpis).find_by(id: session[:onboarding_partner_id])
        end
    end

    def build_or_update_partner
      ActiveRecord::Base.transaction do
        attrs = partner_params.to_h
        attrs[:password] = generated_password
        attrs[:password_confirmation] = attrs[:password]

        partner = onboarding_partner || Partner.new
        partner.assign_attributes(attrs)
        partner.save!

        sync_primary_associations(partner)
        sync_kpi(partner)
        sync_service(partner)
        sync_llm_consent(partner)

        partner
      end
    rescue ActiveRecord::RecordInvalid => e
      e.record
    end

    def sync_primary_associations(partner)
      partner.partner_niches.where(primary: true).update_all(primary: false)
      partner.partner_locations.where(primary: true).update_all(primary: false)

      if partner_params[:niche_id].present?
        niche = Niche.find_by(id: partner_params[:niche_id])
        partner.niches << niche if niche && partner.niches.exclude?(niche)
        partner.partner_niches.find_by(niche: niche)&.update!(primary: true) if niche
      end

      if partner_params[:location_id].present?
        location = Location.find_by(id: partner_params[:location_id])
        partner.locations << location if location && partner.locations.exclude?(location)
        partner.partner_locations.find_by(location: location)&.update!(primary: true) if location
      end
    end

    def sync_kpi(partner)
      return if kpi_params.blank?

      record = partner.current_kpi || partner.partner_kpis.build
      record.assign_attributes(kpi_params)
      record.save!
    end

    def sync_service(partner)
      return if service_params.blank?
      return if service_params.values.all?(&:blank?)

      service = partner.services.first || partner.services.build
      service.assign_attributes(service_params)
      niche_id = sanitized_draft_params[:niche_id].presence
      service.niche_id = niche_id if niche_id.present?
      service.active = true
      service.save!
    end

    def profile_payload(partner)
      {
        id: partner.id,
        company_name: partner.company_name,
        website: partner.website.presence || '—',
        contact_email: partner.contact_email,
        contact_phone: partner.contact_phone.presence || '—',
        telegram_username: partner.telegram_username.presence || '—',
        niche: partner.primary_niche&.name || partner.niches.first&.name || '—',
        geo: partner.primary_location&.name || partner.locations.first&.name || '—',
        budget: partner.collaboration_budget ? money(partner.collaboration_budget) : '—',
        level: partner.level,
        partner_type: partner.partner_type,
        verified: partner.verified?,
        llm_assistance_enabled: partner.llm_consent_at.present?,
        kpi: kpi_payload(partner.current_kpi),
        services: partner.services.active.map do |service|
          {
            name: service.name,
            price_range: service.price_range || '—'
          }
        end
      }
    end

    def onboarding_status(partner, draft)
      if partner
        {
          state: 'saved',
          title: 'Профиль сохранён',
          text: 'Профиль уже существует в базе, и его можно продолжить редактировать через черновик.'
        }
      elsif draft.present?
        {
          state: 'draft',
          title: 'Черновик активен',
          text: 'Данные уже лежат в session, можно продолжать заполнение.'
        }
      else
        {
          state: 'empty',
          title: 'Новый профиль',
          text: 'Заполните базовые данные компании и минимальный набор KPI, чтобы продолжить.'
        }
      end
    end

    def option_payload
      {
        niches: Niche.order(:name).pluck(:id, :name),
        locations: Location.order(:name).pluck(:id, :name),
        levels: Partner.levels.keys.map { |key| [level_label(key), key] },
        partner_types: Partner.partner_types.keys.map { |key| [partner_type_label(key), key] }
      }
    end

    def default_draft
      {
        company_name: '',
        website: '',
        inn: '',
        description: '',
        contact_email: '',
        contact_phone: '',
        telegram_username: '',
        collaboration_budget: '',
        niche_id: '',
        location_id: '',
        level: 'local',
        partner_type: 'owner',
        average_check: '',
        nps_score: '',
        deal_cycle_days: '',
        monthly_clients: '',
        conversion_rate: '',
        service_name: '',
        service_price_from: '',
        service_price_to: '',
        service_duration_days: '',
        llm_assistance_enabled: false
      }
    end

    def sanitized_draft_params
      default_draft.merge(
        params.fetch(:onboarding, {}).permit(
          :company_name, :website, :inn, :description,
          :contact_email, :contact_phone, :telegram_username,
          :collaboration_budget, :niche_id, :location_id,
          :level, :partner_type,
          :average_check, :nps_score, :deal_cycle_days, :monthly_clients, :conversion_rate,
          :service_name, :service_price_from, :service_price_to, :service_duration_days,
          :llm_assistance_enabled
        ).to_h.symbolize_keys
      )
    end

    def partner_params
      onboarding = sanitized_draft_params
      {
        company_name: onboarding[:company_name],
        website: onboarding[:website].presence,
        inn: onboarding[:inn].presence,
        description: onboarding[:description].presence,
        contact_email: onboarding[:contact_email],
        contact_phone: onboarding[:contact_phone].presence,
        telegram_username: onboarding[:telegram_username].presence,
        partner_type: onboarding[:partner_type],
        collaboration_budget: onboarding[:collaboration_budget].presence,
        level: onboarding[:level],
        password: generated_password,
        password_confirmation: generated_password
      }.compact
    end

    def kpi_params
      onboarding = sanitized_draft_params
      {
        average_check: onboarding[:average_check].presence,
        nps_score: onboarding[:nps_score].presence,
        deal_cycle_days: onboarding[:deal_cycle_days].presence,
        monthly_clients: onboarding[:monthly_clients].presence,
        conversion_rate: onboarding[:conversion_rate].presence
      }.compact
    end

    def service_params
      onboarding = sanitized_draft_params
      {
        name: onboarding[:service_name].presence,
        price_from: onboarding[:service_price_from].presence,
        price_to: onboarding[:service_price_to].presence,
        duration_days: onboarding[:service_duration_days].presence,
        niche_id: onboarding[:niche_id].presence
      }.compact
    end

    def generated_password
      @generated_password ||= SecureRandom.hex(12)
    end

    def sync_llm_consent(partner)
      enabled = ActiveModel::Type::Boolean.new.cast(sanitized_draft_params[:llm_assistance_enabled])
      consent_at = enabled ? (partner.llm_consent_at || Time.current) : nil
      partner.update!(llm_consent_at: consent_at)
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

    def level_label(value)
      labels = {
        'local' => 'Локальный',
        'city' => 'Городской',
        'federal' => 'Федеральный',
        'global' => 'Глобальный'
      }

      labels[value.to_s] || value.to_s.humanize
    end

    def partner_type_label(value)
      labels = {
        'owner' => 'Владелец/директор',
        'marketing' => 'Отдел маркетинга',
        'self_employed' => 'Самозанятый'
      }

      labels[value.to_s] || value.to_s.humanize
    end

    def money(value)
      return '—' if value.blank?

      ActionController::Base.helpers.number_to_currency(value, unit: '₽', precision: 0, delimiter: ' ', format: '%n %u')
    end
  end
end
