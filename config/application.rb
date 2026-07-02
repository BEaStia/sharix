# frozen_string_literal: true

require_relative 'boot'

require 'rails'
require 'active_model/railtie'
require 'active_job/railtie'
require 'active_record/railtie'
require 'action_controller/railtie'
require 'action_mailer/railtie'
require 'action_view/railtie'
require 'action_cable/engine'
require 'sprockets/railtie' # Required for ActiveAdmin

Bundler.require(*Rails.groups)
require 'telegram/bot'

module Collab
  class Application < Rails::Application
    config.load_defaults 7.2

    # Autoload paths
    config.autoload_lib(ignore: %w[assets tasks])
    config.autoload_paths += %W[#{config.root}/app/services]

    # Time zone
    config.time_zone = 'Moscow'

    # Locales
    config.i18n.default_locale = :ru
    config.i18n.available_locales = %i[ru en]

    # API mode with exceptions for ActiveAdmin
    config.api_only = true

    # ActiveJob adapter
    config.active_job.queue_adapter = :sidekiq
    config.active_job.queue_name_prefix = "collabix_#{Rails.env}"

    # Generators
    config.generators do |g|
      g.orm :active_record, primary_key_type: :uuid
      g.test_framework :rspec,
                       fixtures: false,
                       view_specs: false,
                       helper_specs: false,
                       routing_specs: false
    end
  end
end
