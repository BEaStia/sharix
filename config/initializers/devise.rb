# frozen_string_literal: true

Devise.setup do |config|
  config.mailer_sender = 'noreply@igor-pavlov.ru'

  require 'devise/orm/active_record'

  config.case_insensitive_keys = [:email]
  config.strip_whitespace_keys = [:email]
  config.skip_session_storage = [:http_auth]
  config.stretches = Rails.env.test? ? 1 : 12
  config.reconfirmable = true
  config.expire_all_remember_me_on_sign_out = true
  config.password_length = 6..128
  config.email_regexp = /\A[^@\s]+@[^@\s]+\z/
  config.reset_password_within = 6.hours
  config.sign_out_via = :delete
  config.responder.error_status = :unprocessable_entity
  config.responder.redirect_status = :see_other

  # JWT Configuration
  config.jwt do |jwt|
    jwt.secret = Rails.application.credentials.secret_key_base || 'test_secret_key_base_for_development'
    jwt.dispatch_requests = [
      ['POST', %r{^/api/v1/partners$}]
    ]
    jwt.revocation_requests = [
      ['DELETE', %r{^/api/v1/logout$}]
    ]
    jwt.expiration_time = 24.hours.to_i
  end
end
