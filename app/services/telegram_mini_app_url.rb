# frozen_string_literal: true

require 'uri'

# Builds public Telegram Mini App URLs for bot buttons and deep links.
class TelegramMiniAppUrl
  def self.call(join_code: nil)
    query = join_code.present? ? "?#{URI.encode_www_form(join_code: join_code)}" : ''

    "#{ENV.fetch('PUBLIC_APP_URL', 'https://clb.igor-pavlov.ru')}/telegram-mini-app#{query}"
  end
end
