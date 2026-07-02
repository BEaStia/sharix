# frozen_string_literal: true

module Web
  class BaseController < InertiaController
    helper_method :current_web_partner

    private

    def current_web_partner
      @current_web_partner ||= begin
        if params[:partner_id].present?
          Partner.includes(:niches, :locations, :services, :partner_kpis).find_by(id: params[:partner_id])
        elsif session[:onboarding_partner_id].present?
          Partner.includes(:niches, :locations, :services, :partner_kpis).find_by(id: session[:onboarding_partner_id])
        else
          Partner.verified.active.includes(:niches, :locations, :services, :partner_kpis).order(created_at: :asc).first
        end
      end
    end

    def require_web_partner!
      return if current_web_partner

      redirect_to onboarding_path, alert: 'Сначала создайте или выберите профиль компании'
    end

    def require_web_moderator!
      return if current_web_partner && @game_session&.moderator_id == current_web_partner.id

      redirect_to game_path(@game_session, partner_id: current_web_partner&.id), alert: 'Только модератор может выполнить это действие'
    end

    def current_web_partner_payload
      return nil unless current_web_partner

      {
        id: current_web_partner.id,
        company_name: current_web_partner.company_name,
        level: current_web_partner.level,
        verified: current_web_partner.verified?,
        chips_count: current_web_partner.chips_count,
        contact_email: current_web_partner.contact_email
      }
    end

    def current_web_moderator?
      current_web_partner && @game_session&.moderator_id == current_web_partner.id
    end
  end
end
