# frozen_string_literal: true

require 'sidekiq'
require 'sidekiq/web'

# Конфигурация Sidekiq
Sidekiq.configure_server do |config|
  config.redis = { url: ENV.fetch('REDIS_URL', 'redis://localhost:6379/0') }

  # Логирование
  config.logger.level = Rails.env.production? ? Logger::INFO : Logger::DEBUG
end

Sidekiq.configure_client do |config|
  config.redis = { url: ENV.fetch('REDIS_URL', 'redis://localhost:6379/0') }
end

# Защита Sidekiq Web UI через ActiveAdmin
if defined?(ActiveAdmin)
  Sidekiq::Web.use Rack::Auth::Basic do |username, password|
    # Простая проверка через ENV или используем ActiveAdmin сессию
    ActiveSupport::SecurityUtils.secure_compare(
      username, ENV.fetch('SIDEKIQ_USERNAME', 'admin')
    ) & ActiveSupport::SecurityUtils.secure_compare(
      password, ENV.fetch('SIDEKIQ_PASSWORD', ENV.fetch('ADMIN_PASSWORD', 'password'))
    )
  end
end
