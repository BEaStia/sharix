# frozen_string_literal: true

# Optional LLM-backed ideation helper.
#
# The service is intentionally dormant unless the endpoint and API key are configured.
# It returns structured suggestions for quest copy and keeps deterministic fallbacks in the caller.
class LlmIdeationService < ApplicationService
  DEFAULT_MAX_TOKENS = 500
  MAX_TEXT_LENGTH = 500
  OUTPUT_KEYS = %i[
    collaboration_hint conversation_starters hypotheses_template moderator_hints match_explanation
  ].freeze
  UNSAFE_OUTPUT = /(?:api[_ -]?key|secret|token|парол|токен)/i

  # rubocop:disable Lint/MissingSuper
  def initialize(partner, options = {})
    @partner = partner
    @quest_type = options[:quest_type]&.to_sym
    @quest = options[:quest]
    @card = options[:card]
    @target_partner = options[:target_partner]
    @provider = options[:provider] || Llm::OpenAiCompatibleProvider.new
  end
  # rubocop:enable Lint/MissingSuper

  def call
    return fallback(:disabled) unless enabled?

    usage_event = reserve_budget
    return fallback(:budget_exhausted) unless usage_event

    output = @provider.generate(
      system_prompt: system_prompt,
      user_prompt: user_prompt,
      max_tokens: max_tokens,
      temperature: temperature
    )
    validated = validate_output(output)
    return fallback(:invalid_output, usage_event: usage_event) unless validated

    usage_event.update!(status: 'success')
    instrument(:success)
    validated
  rescue StandardError => e
    fallback(:provider_error, error_class: e.class.name, usage_event: usage_event)
  end

  private

  def enabled?
    @partner.llm_consent_at.present? && @provider.enabled?
  end

  def temperature
    ENV.fetch('COLLABIX_LLM_TEMPERATURE', '0.3').to_f.clamp(0.0, 1.0)
  end

  def max_tokens
    ENV.fetch('COLLABIX_LLM_MAX_TOKENS', DEFAULT_MAX_TOKENS).to_i.clamp(100, 800)
  end

  def daily_request_limit
    ENV.fetch('COLLABIX_LLM_DAILY_REQUEST_LIMIT', 20).to_i.clamp(1, 500)
  end

  def reserve_budget
    @partner.with_lock do
      today = Time.current.beginning_of_day
      used = LlmUsageEvent.where(partner: @partner, created_at: today...).count
      return if used >= daily_request_limit

      LlmUsageEvent.create!(
        partner: @partner,
        provider: @provider.class.name,
        model: @provider.respond_to?(:model) ? @provider.model : nil,
        status: 'started',
        token_budget: max_tokens
      )
    end
  end

  def system_prompt
    <<~TEXT.strip
      Ты помощник для продукта Collabix. Верни только JSON без markdown.
      Нужны короткие, практичные и безопасные подсказки для бизнес-игры.
      Не придумывай факты о компаниях и не запрашивай персональные данные, секреты или доступы.
    TEXT
  end

  def user_prompt
    parts = [
      "Тип квеста: #{@quest_type}",
      "Ниша: #{partner_niches}",
      "Гео: #{partner_locations}",
      "Уровень: #{@partner.level}",
      "Карточка: #{card_summary}",
      "Партнёр для нетворкинга: #{target_partner_summary}",
      "Текущее задание: #{quest_summary}"
    ]

    <<~TEXT.strip
      Сгенерируй JSON с ключами:
      - collaboration_hint: string
      - conversation_starters: array of 2-4 short strings
      - hypotheses_template: array of exactly 3 objects with title and hint
      - moderator_hints: array of 1-3 short strings
      - match_explanation: string

      Содержимое должно помогать игроку быстро придумать коллаборацию.
      #{parts.join("\n")}
    TEXT
  end

  def partner_niches
    @partner.niches.pluck(:name).presence || ['—']
  end

  def partner_locations
    @partner.locations.pluck(:name).presence || ['—']
  end

  def card_summary
    return '—' unless @card

    [@card.name, @card.niche&.name, @card.level, @card.description].compact.join(' · ')
  end

  def target_partner_summary
    return '—' unless @target_partner

    [@target_partner.niches.pluck(:name), @target_partner.level].compact.join(' · ')
  end

  def quest_summary
    return '—' unless @quest

    [@quest.title, @quest.instructions, @quest.difficulty].compact.join(' · ')
  end

  def validate_output(output)
    return unless output.is_a?(Hash)

    data = output.deep_symbolize_keys.slice(*OUTPUT_KEYS)
    return unless data.keys.sort == OUTPUT_KEYS.sort
    return unless valid_text?(data[:collaboration_hint]) && valid_text?(data[:match_explanation])
    return unless valid_string_list?(data[:conversation_starters], 2..4)
    return unless valid_string_list?(data[:moderator_hints], 1..3)
    return unless valid_hypotheses?(data[:hypotheses_template])
    return if data.to_json.match?(UNSAFE_OUTPUT)

    data
  end

  def valid_text?(value)
    value.is_a?(String) && value.present? && value.length <= MAX_TEXT_LENGTH
  end

  def valid_string_list?(value, size)
    value.is_a?(Array) && size.cover?(value.size) && value.all? { |item| valid_text?(item) }
  end

  def valid_hypotheses?(value)
    value.is_a?(Array) && value.size == 3 && value.all? do |item|
      next false unless item.is_a?(Hash)

      hypothesis = item.to_h.deep_symbolize_keys
      hypothesis.keys.sort == %i[hint title] && valid_text?(hypothesis[:title]) && valid_text?(hypothesis[:hint])
    end
  end

  def fallback(reason, error_class: nil, usage_event: nil)
    usage_event&.update(status: reason.to_s) if LlmUsageEvent::STATUSES.include?(reason.to_s)
    instrument(:fallback, reason: reason, error_class: error_class)
    {}
  end

  def instrument(status, reason: nil, error_class: nil)
    ActiveSupport::Notifications.instrument(
      'llm.ideation.collabix',
      status: status,
      reason: reason,
      error_class: error_class,
      provider: @provider.class.name,
      model: @provider.respond_to?(:model) ? @provider.model : nil,
      quest_type: @quest_type
    )
  end
end
