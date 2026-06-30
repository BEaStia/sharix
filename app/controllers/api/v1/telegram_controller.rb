# frozen_string_literal: true

module Api
  module V1
    # Контроллер для Telegram webhook
    class TelegramController < ApplicationController
      skip_before_action :authenticate_partner!, raise: false

      # POST /api/v1/telegram/webhook
      def webhook
        TelegramBotService.process(telegram_params)
        head :ok
      rescue StandardError => e
        Rails.logger.error("Telegram webhook error: #{e.message}")
        head :ok # Всегда отвечаем 200, чтобы Telegram не повторял запросы
      end

      private

      def telegram_params
        params.permit!.to_h
      end
    end
  end
end
