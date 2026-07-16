# frozen_string_literal: true

require 'json'
require 'openssl'
require 'securerandom'
require 'uri'

# Verifies Telegram Mini App initData and maps the Telegram user to a Partner.
class TelegramMiniAppAuthenticator
  Result = Data.define(:success?, :partner, :error, :telegram_user)

  MAX_AUTH_AGE = 24.hours

  def self.call(init_data, now: Time.current)
    new(init_data, now: now).call
  end

  def initialize(init_data, now: Time.current)
    @init_data = init_data.to_s
    @now = now
  end

  def call
    return failure('Пустые данные Telegram Mini App') if @init_data.blank?
    return failure('TELEGRAM_BOT_TOKEN не настроен') if bot_token.blank?

    values = parse_init_data
    return failure('Подпись Telegram Mini App отсутствует') if values['hash'].blank?
    return failure('Подпись Telegram Mini App неверна') unless valid_hash?(values)
    return failure('Сессия Telegram Mini App устарела') unless fresh_auth_date?(values['auth_date'])

    telegram_user = parse_user(values['user'])
    return failure('Telegram user не найден') if telegram_user.blank? || telegram_user['id'].blank?

    partner = upsert_partner(telegram_user)
    Result.new(success?: true, partner: partner, error: nil, telegram_user: telegram_user)
  rescue JSON::ParserError, URI::InvalidURIError
    failure('Некорректные данные Telegram Mini App')
  rescue ActiveRecord::RecordInvalid => e
    failure(e.record.errors.full_messages.to_sentence)
  end

  private

  def parse_init_data
    URI.decode_www_form(@init_data).to_h
  end

  def valid_hash?(values)
    provided_hash = values.fetch('hash')
    data_check_string = values.except('hash').sort.map { |key, value| "#{key}=#{value}" }.join("\n")
    secret_key = OpenSSL::HMAC.digest('SHA256', 'WebAppData', bot_token)
    expected_hash = OpenSSL::HMAC.hexdigest('SHA256', secret_key, data_check_string)

    ActiveSupport::SecurityUtils.secure_compare(expected_hash, provided_hash)
  end

  def fresh_auth_date?(auth_date)
    return false if auth_date.blank?

    auth_time = Time.zone.at(Integer(auth_date))
    auth_time >= @now - MAX_AUTH_AGE
  rescue ArgumentError
    false
  end

  def parse_user(value)
    return nil if value.blank?

    JSON.parse(value)
  end

  def upsert_partner(telegram_user)
    telegram_id = telegram_user.fetch('id').to_s
    username = telegram_user['username'].presence
    display_name = [telegram_user['first_name'], telegram_user['last_name']].compact_blank.join(' ').presence

    Partner.find_or_initialize_by(telegram_id: telegram_id).tap do |partner|
      partner.telegram_username = username if username.present?
      partner.company_name = display_name || username || partner.company_name || 'Telegram пользователь'
      partner.contact_email ||= "tg_#{telegram_id}@clb.igor-pavlov.ru"
      partner.password ||= SecureRandom.hex(16) if partner.new_record?
      partner.active = true if partner.active.nil?
      partner.save!
    end
  end

  def bot_token
    ENV.fetch('TELEGRAM_BOT_TOKEN', nil).to_s
  end

  def failure(error)
    Result.new(success?: false, partner: nil, error: error, telegram_user: nil)
  end
end
