# frozen_string_literal: true

module Llm
  # Minimal provider adapter for OpenAI-compatible chat completion APIs.
  class OpenAiCompatibleProvider
    DEFAULT_MODEL = 'gpt-4o-mini'
    DEFAULT_PATH = '/chat/completions'
    DEFAULT_TIMEOUT_SECONDS = 8

    attr_reader :model

    def initialize(options = {})
      @endpoint = options.fetch(:endpoint) { ENV.fetch('COLLABIX_LLM_ENDPOINT', nil) }
      @api_key = options.fetch(:api_key) { ENV.fetch('COLLABIX_LLM_API_KEY', nil) }
      @model = options.fetch(:model) { ENV.fetch('COLLABIX_LLM_MODEL', DEFAULT_MODEL) }
      @path = options.fetch(:path) { ENV.fetch('COLLABIX_LLM_PATH', DEFAULT_PATH) }
      @timeout = bounded_integer(
        options.fetch(:timeout) { ENV.fetch('COLLABIX_LLM_TIMEOUT_SECONDS', DEFAULT_TIMEOUT_SECONDS) },
        1..15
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

      parse_response(response.body)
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
      end
    end

    def parse_response(body)
      data = body.is_a?(String) ? JSON.parse(body) : body
      content = data&.dig('choices', 0, 'message', 'content') || data&.dig(:choices, 0, :message, :content)
      raise JSON::ParserError, 'LLM response has no content' if content.blank?

      JSON.parse(extract_json(content)).deep_symbolize_keys
    end

    def extract_json(content)
      trimmed = content.to_s.strip
      return trimmed if trimmed.start_with?('{')

      trimmed[/\{.*\}/m] || trimmed
    end

    def bounded_integer(value, range)
      value.to_i.clamp(range.begin, range.end)
    end
  end
end
