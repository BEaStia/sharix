# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TelegramMiniAppAuthenticator do
  let(:bot_token) { '123456:test-token' }
  let(:auth_time) { Time.zone.parse('2026-07-08 12:00:00') }
  let(:telegram_user) do
    {
      id: 777_001,
      first_name: 'Виктория',
      last_name: 'Викторова',
      username: 'sharix_owner'
    }
  end

  before do
    allow(ENV).to receive(:fetch).with('TELEGRAM_BOT_TOKEN', nil).and_return(bot_token)
  end

  def signed_init_data(values)
    encoded_values = values.transform_values { |value| value.is_a?(String) ? value : value.to_json }
    data_check_string = encoded_values.sort.map { |key, value| "#{key}=#{value}" }.join("\n")
    secret_key = OpenSSL::HMAC.digest('SHA256', 'WebAppData', bot_token)
    hash = OpenSSL::HMAC.hexdigest('SHA256', secret_key, data_check_string)

    URI.encode_www_form(encoded_values.merge('hash' => hash))
  end

  it 'creates a partner from valid Telegram Mini App initData' do
    init_data = signed_init_data(
      'auth_date' => auth_time.to_i.to_s,
      'query_id' => 'query-1',
      'user' => telegram_user
    )

    result = described_class.call(init_data, now: auth_time + 5.minutes)

    expect(result).to be_success
    expect(result.partner.telegram_id).to eq('777001')
    expect(result.partner.telegram_username).to eq('sharix_owner')
    expect(result.partner.company_name).to eq('Виктория Викторова')
    expect(result.partner.contact_email).to eq('tg_777001@clb.igor-pavlov.ru')
  end

  it 'rejects tampered initData' do
    init_data = signed_init_data(
      'auth_date' => auth_time.to_i.to_s,
      'user' => telegram_user
    ).sub('sharix_owner', 'attacker')

    expect { described_class.call(init_data, now: auth_time) }.not_to change(Partner, :count)

    result = described_class.call(init_data, now: auth_time)
    expect(result).not_to be_success
    expect(result.error).to include('Подпись')
  end

  it 'rejects stale initData' do
    init_data = signed_init_data(
      'auth_date' => auth_time.to_i.to_s,
      'user' => telegram_user
    )

    result = described_class.call(init_data, now: auth_time + 25.hours)

    expect(result).not_to be_success
    expect(result.error).to include('устарела')
  end
end
