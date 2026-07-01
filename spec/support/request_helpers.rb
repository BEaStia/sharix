# frozen_string_literal: true

# Shared response parsing and bearer-token helpers for request specs.
module RequestHelpers
  def json_response
    JSON.parse(response.body)
  end

  def auth_headers(partner)
    token = generate_jwt_token(partner)
    { 'Authorization' => "Bearer #{token}" }
  end

  def generate_jwt_token(partner)
    JWT.encode(
      { partner_id: partner.id, exp: 24.hours.from_now.to_i },
      Rails.application.credentials.secret_key_base || 'test_secret_key'
    )
  end
end

RSpec.configure do |config|
  config.include RequestHelpers, type: :request
end
