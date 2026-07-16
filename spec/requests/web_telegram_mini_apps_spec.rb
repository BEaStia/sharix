# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Web::TelegramMiniApps' do
  let(:bot_token) { '123456:test-token' }
  let(:auth_time) { Time.zone.parse('2026-07-08 12:00:00') }

  before do
    allow(ENV).to receive(:fetch).with('TELEGRAM_BOT_TOKEN', nil).and_return(bot_token)
    travel_to auth_time
  end

  def signed_init_data(user:)
    values = {
      'auth_date' => auth_time.to_i.to_s,
      'query_id' => 'query-1',
      'user' => user.to_json
    }
    data_check_string = values.sort.map { |key, value| "#{key}=#{value}" }.join("\n")
    secret_key = OpenSSL::HMAC.digest('SHA256', 'WebAppData', bot_token)
    hash = OpenSSL::HMAC.hexdigest('SHA256', secret_key, data_check_string)

    URI.encode_www_form(values.merge('hash' => hash))
  end

  it 'renders the Mini App shell' do
    get '/telegram-mini-app', params: { join_code: 'abc123' }

    expect(response).to have_http_status(:ok)
    expect(inertia).to be_inertia_response
    expect(inertia).to render_component('web/telegram_mini_apps/show')
    expect(inertia.props['join_code']).to eq('ABC123')
  end

  it 'bootstraps a Telegram partner and returns game redirect' do
    init_data = signed_init_data(
      user: {
        id: 555_123,
        first_name: 'Игрок',
        username: 'player555'
      }
    )

    post '/telegram-mini-app/session', params: {
      init_data: init_data,
      join_code: 'room77'
    }, as: :json

    expect(response).to have_http_status(:ok)
    payload = response.parsed_body
    partner = Partner.find_by!(telegram_id: '555123')

    expect(payload['partner']['id']).to eq(partner.id)
    expect(payload['redirect_path']).to eq("/game?join_code=ROOM77&mini_app=1&partner_id=#{partner.id}")
  end

  it 'rejects invalid initData' do
    expect do
      post '/telegram-mini-app/session', params: { init_data: 'auth_date=1&hash=bad' }, as: :json
    end.not_to change(Partner, :count)

    expect(response).to have_http_status(:unauthorized)
  end
end
