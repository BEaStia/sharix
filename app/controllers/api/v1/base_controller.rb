# frozen_string_literal: true

module Api
  module V1
    class BaseController < ApplicationController
      before_action :authenticate_partner!

      private

      def authenticate_partner!
        # JWT аутентификация через Devise
        authenticate_with_http_token do |token, _options|
          begin
            jwt_payload = JWT.decode(token, Rails.application.credentials.secret_key_base).first
            @current_partner = Partner.find(jwt_payload['partner_id'])
          rescue JWT::DecodeError, ActiveRecord::RecordNotFound
            render_unauthorized
          end
        end || render_unauthorized
      end

      def render_unauthorized
        render json: { error: 'Требуется авторизация' }, status: :unauthorized
      end

      def current_partner
        @current_partner
      end

      # Пагинация
      def page_params
        {
          page: params[:page] || 1,
          per_page: [params[:per_page]&.to_i || 20, 100].min
        }
      end
    end
  end
end
