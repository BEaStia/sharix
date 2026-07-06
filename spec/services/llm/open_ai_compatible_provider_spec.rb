# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Llm::OpenAiCompatibleProvider do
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
  end
end
