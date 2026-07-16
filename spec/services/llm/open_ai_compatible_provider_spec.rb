# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Llm::OpenAiCompatibleProvider do
  before do
    allow(ENV).to receive(:fetch).and_call_original
  end

  describe '#generate' do
    it 'sends the bounded generation contract and parses JSON content' do
      response = instance_double(
        Faraday::Response,
        body: {
          'choices' => [
            { 'message' => { 'content' => { collaboration_hint: 'Короткий пилот' }.to_json } }
          ]
        }
      )
      connection = instance_double(Faraday::Connection)
      request = Struct.new(:body).new
      allow(connection).to receive(:post).and_yield(request).and_return(response)

      provider = described_class.new(
        endpoint: 'https://llm.example.test',
        api_key: 'test-key',
        model: 'test-model',
        connection: connection
      )

      result = provider.generate(
        system_prompt: 'system',
        user_prompt: 'user',
        max_tokens: 300,
        temperature: 0.2
      )

      expect(result).to eq(collaboration_hint: 'Короткий пилот')
      expect(JSON.parse(request.body)).to include('model' => 'test-model', 'max_tokens' => 300, 'temperature' => 0.2)
    end

    it 'supports OpenRouter environment aliases without SHARIX_LLM variables' do
      allow(ENV).to receive(:fetch).with('LLM_PROVIDER', nil).and_return('openrouter')
      allow(ENV).to receive(:fetch).with('OPENROUTER_API_KEY', nil).and_return('test-openrouter-key')
      allow(ENV).to receive(:fetch).with('OPENROUTER_MODEL', described_class::DEFAULT_MODEL).and_return('qwen/qwen3.7-plus')
      allow(ENV).to receive(:fetch).with('SHARIX_LLM_PATH', described_class::DEFAULT_PATH).and_return(described_class::DEFAULT_PATH)
      allow(ENV).to receive(:fetch).with('SHARIX_LLM_TIMEOUT_SECONDS', described_class::DEFAULT_TIMEOUT_SECONDS).and_return('8')

      response = instance_double(
        Faraday::Response,
        body: {
          'choices' => [
            { 'message' => { 'content' => { collaboration_hint: 'OpenRouter работает' }.to_json } }
          ]
        }
      )
      connection = instance_double(Faraday::Connection)
      request = Struct.new(:body).new
      allow(connection).to receive(:post).and_yield(request).and_return(response)

      provider = described_class.new(connection: connection)

      expect(provider).to be_enabled

      result = provider.generate(
        system_prompt: 'system',
        user_prompt: 'user',
        max_tokens: 300,
        temperature: 0.2
      )

      expect(result).to eq(collaboration_hint: 'OpenRouter работает')
      expect(JSON.parse(request.body)).to include('model' => 'qwen/qwen3.7-plus')
      expect(connection).to have_received(:post).with('chat/completions')
    end

    it 'allows longer provider timeouts for slow reasoning models' do
      response = instance_double(
        Faraday::Response,
        body: {
          'choices' => [
            { 'message' => { 'content' => { collaboration_hint: 'Длинный ответ обработан' }.to_json } }
          ]
        }
      )
      request = Struct.new(:body).new

      provider = described_class.new(
        endpoint: 'https://llm.example.test',
        api_key: 'test-key',
        model: 'test-model',
        timeout: 120
      )
      connection = provider.send(:connection)

      allow(connection).to receive(:post).and_yield(request).and_return(response)

      provider.generate(
        system_prompt: 'system',
        user_prompt: 'user',
        max_tokens: 300,
        temperature: 0.2
      )

      expect(connection.options.timeout).to eq(120)
      expect(connection.options.open_timeout).to eq(120)
    end

    it 'raises diagnostic provider error when API returns an HTML page' do
      response = instance_double(Faraday::Response, status: 200, body: '<!DOCTYPE html><title>OpenRouter</title>')
      connection = instance_double(Faraday::Connection)
      allow(connection).to receive(:post).and_return(response)

      provider = described_class.new(
        endpoint: 'https://llm.example.test',
        api_key: 'test-key',
        model: 'test-model',
        connection: connection
      )

      expect do
        provider.generate(system_prompt: 'system', user_prompt: 'user', max_tokens: 300, temperature: 0.2)
      end.to raise_error(described_class::ProviderError) { |error|
        expect(error.message).to eq('LLM content is not valid JSON')
        expect(error.diagnostics).to include(response_status: 200)
        expect(error.diagnostics.dig(:response_body, :type)).to eq('string')
        expect(error.diagnostics.dig(:response_body, :excerpt)).to include('OpenRouter')
      }
    end

    it 'raises diagnostic provider error when JSON has no assistant content' do
      response = instance_double(Faraday::Response, status: 200, body: { 'error' => { 'message' => 'model unavailable' } })
      connection = instance_double(Faraday::Connection)
      allow(connection).to receive(:post).and_return(response)

      provider = described_class.new(
        endpoint: 'https://llm.example.test',
        api_key: 'test-key',
        model: 'test-model',
        connection: connection
      )

      expect do
        provider.generate(system_prompt: 'system', user_prompt: 'user', max_tokens: 300, temperature: 0.2)
      end.to raise_error(described_class::ProviderError) { |error|
        expect(error.message).to eq('LLM response has no content')
        expect(error.diagnostics.dig(:response_body, :error)).to include('model unavailable')
      }
    end
  end
end
