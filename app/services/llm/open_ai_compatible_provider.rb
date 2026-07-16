# frozen_string_literal: true

module Llm
  # Minimal provider adapter for OpenAI-compatible chat completion APIs.
  class OpenAiCompatibleProvider
    # Carries sanitized provider diagnostics for fallback logging.
    class ProviderError < StandardError
      attr_reader :diagnostics

      def initialize(message, diagnostics = {})
        super(message)
        @diagnostics = diagnostics.compact
      end
    end

    DEFAULT_MODEL = 'gpt-4o-mini'
    OPENROUTER_ENDPOINT = 'https://openrouter.ai/api/v1'
    DEFAULT_PATH = 'chat/completions'
    DEFAULT_TIMEOUT_SECONDS = 45
    TIMEOUT_RANGE = 1..180

    attr_reader :model

    def initialize(options = {})
      @provider_name = options.fetch(:provider_name) { ENV.fetch('LLM_PROVIDER', nil).to_s.downcase.presence }
      @endpoint = options.fetch(:endpoint) { endpoint_from_env }
      @api_key = options.fetch(:api_key) { api_key_from_env }
      @model = options.fetch(:model) { model_from_env }
      @path = options.fetch(:path) { ENV.fetch('SHARIX_LLM_PATH', DEFAULT_PATH) }
      @timeout = bounded_integer(
        options.fetch(:timeout) { ENV.fetch('SHARIX_LLM_TIMEOUT_SECONDS', DEFAULT_TIMEOUT_SECONDS) },
        TIMEOUT_RANGE
      )
      @connection = options[:connection]
    end

    def enabled?
      @endpoint.present? && @api_key.present?
    end

    def generate(system_prompt:, user_prompt:, max_tokens:, temperature:)
      response = connection.post(@path) do |request|
        request.body = {
          model: @model,
          max_tokens: max_tokens,
          temperature: temperature,
          response_format: { type: 'json_object' },
          messages: [
            { role: 'system', content: system_prompt },
            { role: 'user', content: user_prompt }
          ]
        }.to_json
      end

      raise_provider_error('LLM HTTP error', response) if http_error?(response)

      parse_response(response.body, response_status(response))
    rescue ProviderError
      raise
    rescue JSON::ParserError => e
      raise ProviderError.new(
        e.message,
        response_status: response_status(response),
        response_body: response_body_summary(response&.body),
        cause_class: e.class.name
      )
    rescue Faraday::Error => e
      raise ProviderError.new(e.message, error_class: e.class.name)
    end

    private

    def connection
      @connection ||= Faraday.new(url: @endpoint) do |faraday|
        faraday.request :json
        faraday.response :json
        faraday.adapter Faraday.default_adapter
        faraday.options.timeout = @timeout
        faraday.options.open_timeout = @timeout
        faraday.headers['Authorization'] = "Bearer #{@api_key}"
        faraday.headers['Content-Type'] = 'application/json'
        faraday.headers['HTTP-Referer'] = ENV.fetch('OPENROUTER_SITE_URL', ENV.fetch('PUBLIC_APP_URL', 'https://clb.igor-pavlov.ru')) if openrouter?
        faraday.headers['X-Title'] = ENV.fetch('OPENROUTER_APP_NAME', 'Sharix') if openrouter?
      end
    end

    def endpoint_from_env
      return OPENROUTER_ENDPOINT if openrouter?

      ENV.fetch('SHARIX_LLM_ENDPOINT', nil)
    end

    def api_key_from_env
      return ENV.fetch('OPENROUTER_API_KEY', nil) if openrouter?

      ENV.fetch('SHARIX_LLM_API_KEY', nil)
    end

    def model_from_env
      return ENV.fetch('OPENROUTER_MODEL', DEFAULT_MODEL) if openrouter?

      ENV.fetch('SHARIX_LLM_MODEL', DEFAULT_MODEL)
    end

    def openrouter?
      @provider_name == 'openrouter'
    end

    def parse_response(body, status)
      content = nil
      data = body.is_a?(String) ? JSON.parse(body) : body
      content = data&.dig('choices', 0, 'message', 'content') || data&.dig(:choices, 0, :message, :content)
      if content.blank?
        raise ProviderError.new(
          'LLM response has no content',
          response_status: status,
          response_body: response_body_summary(body)
        )
      end

      JSON.parse(extract_json(content)).deep_symbolize_keys
    rescue JSON::ParserError => e
      raise ProviderError.new(
        'LLM content is not valid JSON',
        response_status: status,
        response_body: response_body_summary(body),
        content_excerpt: sanitize_excerpt(content),
        cause_class: e.class.name
      )
    end

    def extract_json(content)
      trimmed = content.to_s.strip
      return trimmed if trimmed.start_with?('{')

      trimmed[/\{.*\}/m] || trimmed
    end

    def bounded_integer(value, range)
      value.to_i.clamp(range.begin, range.end)
    end

    def http_error?(response)
      status = response_status(response)
      status.present? && status >= 400
    end

    def raise_provider_error(message, response)
      raise ProviderError.new(
        message,
        response_status: response_status(response),
        response_body: response_body_summary(response&.body)
      )
    end

    def response_status(response)
      response.respond_to?(:status) ? response.status : nil
    end

    def response_body_summary(body)
      case body
      when Hash
        content = body.dig('choices', 0, 'message', 'content') || body.dig(:choices, 0, :message, :content)
        {
          type: 'json',
          keys: body.keys.first(8),
          error: body_error_summary(body),
          choices_count: choices_count(body),
          finish_reason: body.dig('choices', 0, 'finish_reason') || body.dig(:choices, 0, :finish_reason),
          content_length: content.to_s.length,
          content_excerpt: sanitize_excerpt(content)
        }.compact
      when String
        {
          type: 'string',
          length: body.length,
          excerpt: sanitize_excerpt(body)
        }
      else
        {
          type: body.class.name
        }
      end
    end

    def body_error_summary(body)
      error = body['error'] || body[:error]
      return unless error

      sanitize_excerpt(error.to_json)
    end

    def choices_count(body)
      choices = body['choices'] || body[:choices]
      choices.respond_to?(:size) ? choices.size : nil
    end

    def sanitize_excerpt(value)
      value.to_s
           .gsub(%r{Bearer\s+[A-Za-z0-9._~+\-/]+=*}i, 'Bearer [FILTERED]')
           .gsub(/sk-[A-Za-z0-9._~+-]+/i, '[FILTERED_KEY]')
           .squish
           .first(500)
    end
  end
end
