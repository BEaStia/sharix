# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Telegram Webhook' do
  let(:telegram_update) do
    {
      'update_id' => 123_456,
      'message' => {
        'message_id' => 1,
        'from' => {
          'id' => 99_999,
          'is_bot' => false,
          'first_name' => 'Test',
          'username' => 'testuser',
          'language_code' => 'ru'
        },
        'chat' => { 'id' => 99_999, 'type' => 'private' },
        'date' => Time.current.to_i,
        'text' => '/start'
      }
    }
  end

  before do
    allow(ENV).to receive(:fetch).with('TELEGRAM_BOT_TOKEN', nil).and_return('test_token')
    api_double = double('telegram_api', send_message: true, answer_callback_query: true)
    client_double = double('telegram_client', api: api_double)
    allow(Telegram::Bot::Client).to receive(:new).and_return(client_double)
  end

  describe 'POST /api/v1/telegram/webhook' do
    it 'passes only the Telegram fields used by the bot service' do
      allow(TelegramBotService).to receive(:process)
      telegram_update['unexpected'] = { 'admin' => true }

      post '/api/v1/telegram/webhook', params: telegram_update, as: :json

      expect(TelegramBotService).to have_received(:process) do |payload|
        expect(payload).to include('update_id' => 123_456)
        expect(payload).not_to include('unexpected')
      end
    end

    it 'returns 200 OK for valid update' do
      post '/api/v1/telegram/webhook', params: telegram_update, as: :json

      expect(response).to have_http_status(:ok)
    end

    it 'does not require authentication' do
      post '/api/v1/telegram/webhook', params: telegram_update, as: :json

      expect(response).to have_http_status(:ok)
    end

    context 'when /help command' do
      let(:telegram_update) do
        super().tap { |h| h['message']['text'] = '/help' }
      end

      it 'returns 200 and processes command' do
        post '/api/v1/telegram/webhook', params: telegram_update, as: :json

        expect(response).to have_http_status(:ok)
      end
    end

    context 'when service raises' do
      before do
        allow(TelegramBotService).to receive(:process).and_raise(StandardError.new('test error'))
      end

      it 'returns 200 anyway to prevent Telegram retries' do
        post '/api/v1/telegram/webhook', params: telegram_update, as: :json

        expect(response).to have_http_status(:ok)
      end
    end
  end
end
