# frozen_string_literal: true

module Web
  # Entry point for opening the existing web game inside Telegram Mini Apps.
  class TelegramMiniAppsController < BaseController
    def show
      render inertia: {
        join_code: params[:join_code].to_s.strip.upcase.presence,
        game_path: games_path,
        onboarding_path: onboarding_path,
        session_path: telegram_mini_app_session_path
      }
    end

    def create
      result = TelegramMiniAppAuthenticator.call(params[:init_data])

      unless result.success?
        render json: { error: result.error }, status: :unauthorized
        return
      end

      redirect_params = {
        partner_id: result.partner.id,
        mini_app: 1
      }
      redirect_params[:join_code] = params[:join_code].to_s.strip.upcase if params[:join_code].present?

      render json: {
        partner: current_partner_payload(result.partner),
        redirect_path: games_path(redirect_params)
      }
    end

    private

    def current_partner_payload(partner)
      {
        id: partner.id,
        company_name: partner.company_name,
        telegram_username: partner.telegram_username,
        verified: partner.verified?
      }
    end
  end
end
