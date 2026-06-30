# frozen_string_literal: true

ActiveAdmin.setup do |config|
  config.site_title = 'Collabix Admin'
  config.authentication_method = :authenticate_admin_user!
  config.current_user_method = :current_admin_user
  config.logout_link_path = :destroy_admin_user_session_path
  config.root_to = 'partners#index'
  config.batch_actions = true
  config.filter_attributes = [:encrypted_password, :password, :password_confirmation]
  config.localize_format = :long

  config.namespace :admin do |admin|
    admin.build_menu do |menu|
      menu.add label: 'Партнеры', priority: 1
      menu.add label: 'Коллаборации', priority: 2
      menu.add label: 'Игра', priority: 3
      menu.add label: 'Справочники', priority: 4
    end
  end

  # Для работы с API-only Rails приложением
  config.before_action do
    ActiveStorage::Current.url_options = { host: request.base_url } if defined?(ActiveStorage)
  end
end

# Middleware для ActiveAdmin в API-only режиме
Rails.application.config.middleware.use ActionDispatch::Flash
Rails.application.config.middleware.use Rack::MethodOverride
Rails.application.config.middleware.use ActionDispatch::Cookies
Rails.application.config.middleware.use ActionDispatch::Session::CookieStore, key: '_collabix_session'
