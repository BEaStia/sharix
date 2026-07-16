# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TelegramBotService do
  let(:chat_id) { 99_999 }
  let(:user_id) { 99_999 }
  let(:api_double) { double('telegram_api', send_message: true, answer_callback_query: true) }
  let(:bot_double) { double('telegram_client', api: api_double) }

  before do
    allow(ENV).to receive(:fetch).with('TELEGRAM_BOT_TOKEN', nil).and_return('test_token')
    allow(Telegram::Bot::Client).to receive(:new).and_return(bot_double)
  end

  def build_message(text:, username: 'testuser')
    {
      'message' => {
        'message_id' => 1,
        'from' => { 'id' => user_id, 'is_bot' => false, 'first_name' => 'Test', 'username' => username },
        'chat' => { 'id' => chat_id, 'type' => 'private' },
        'date' => Time.current.to_i,
        'text' => text
      }
    }
  end

  describe '.process' do
    context 'with /help' do
      it 'sends help message' do
        params = build_message(text: '/help')

        described_class.process(params)

        expect(api_double).to have_received(:send_message).with(
          hash_including(chat_id: chat_id, parse_mode: 'Markdown')
        )
      end
    end

    context 'with /start for new user' do
      it 'creates partner and asks for company name' do
        params = build_message(text: '/start')

        expect { described_class.process(params) }.to change(Partner, :count).by(1)

        expect(api_double).to have_received(:send_message).with(
          hash_including(chat_id: chat_id, text: include('название вашей компании'))
        )
      end

      it 'sets pending registration in cache' do
        params = build_message(text: '/start')
        allow(Rails.cache).to receive(:write)
        allow(Rails.cache).to receive(:read).and_return(nil)

        described_class.process(params)

        expect(Rails.cache).to have_received(:write).with(
          "telegram:registration:#{user_id}",
          true,
          expires_in: 30.minutes
        )
      end
    end

    context 'with registration company name reply' do
      let!(:partner) do
        create(:partner, telegram_id: user_id.to_s, company_name: 'Новый партнер',
               contact_email: "tg_#{user_id}@clb.igor-pavlov.ru")
      end

      before do
        allow(Rails.cache).to receive(:read) do |key|
          key == "telegram:registration:#{user_id}" ? true : nil
        end
        allow(Rails.cache).to receive(:delete)
      end

      it 'updates company name and clears cache' do
        params = build_message(text: 'ООО Ромашка')

        described_class.process(params)

        expect(partner.reload.company_name).to eq('ООО Ромашка')
        expect(Rails.cache).to have_received(:delete).with("telegram:registration:#{user_id}")
        expect(api_double).to have_received(:send_message).with(
          hash_including(text: include('Профиль создан'))
        )
      end

      it 'rejects blank company name' do
        params = build_message(text: '   ')

        described_class.process(params)

        expect(partner.reload.company_name).to eq('Новый партнер')
        expect(api_double).to have_received(:send_message).with(
          hash_including(text: include('непустое название'))
        )
      end
    end

    context 'with /start for existing partner' do
      let!(:partner) do
        create(:partner, :complete, telegram_id: user_id.to_s, company_name: 'Моя компания')
      end

      before do
        allow(Rails.cache).to receive(:read) do |key|
          key == "telegram:registration:#{user_id}" ? false : nil
        end
      end

      it 'sends welcome with profile' do
        params = build_message(text: '/start')

        described_class.process(params)

        expect(api_double).to have_received(:send_message).with(
          hash_including(text: satisfy { |text| text.include?('Моя компания') && text.include?('Добро пожаловать') })
        )
      end
    end

    context 'with /profile for unregistered user' do
      it 'sends auth required' do
        params = build_message(text: '/profile')

        described_class.process(params)

        expect(api_double).to have_received(:send_message).with(
          hash_including(text: satisfy { |text| text.include?('не зарегистрированы') && text.include?('/start') })
        )
      end
    end

    context 'with /profile for registered partner' do
      let!(:partner) { create(:partner, :complete, telegram_id: user_id.to_s) }

      it 'sends profile info' do
        params = build_message(text: '/profile')

        described_class.process(params)

        expect(api_double).to have_received(:send_message).with(
          hash_including(chat_id: chat_id, parse_mode: 'Markdown', text: include(partner.company_name))
        )
      end
    end

    context 'with /game' do
      let!(:partner) { create(:partner, :complete, telegram_id: user_id.to_s) }

      before do
        allow(ENV).to receive(:fetch).with('PUBLIC_APP_URL', 'https://clb.igor-pavlov.ru').and_return('https://example.test')
      end

      it 'opens the Telegram Mini App when no waiting rooms exist' do
        params = build_message(text: '/game')

        described_class.process(params)

        expect(api_double).to have_received(:send_message).with(
          hash_including(
            reply_markup: {
              inline_keyboard: [[
                {
                  text: '🎮 Играть в Telegram',
                  web_app: { url: 'https://example.test/telegram-mini-app' }
                }
              ]]
            }
          )
        )
      end

      it 'opens a waiting room through the Telegram Mini App' do
        game = create(:game_session, moderator: partner)

        params = build_message(text: '/game')

        described_class.process(params)

        expect(api_double).to have_received(:send_message).with(
          hash_including(
            reply_markup: {
              inline_keyboard: [[
                {
                  text: "🎮 #{game.join_code}",
                  web_app: { url: "https://example.test/telegram-mini-app?join_code=#{game.join_code}" }
                }
              ]]
            }
          )
        )
      end
    end

    context 'with unknown command' do
      it 'sends unknown command message' do
        params = build_message(text: '/foo')

        described_class.process(params)

        expect(api_double).to have_received(:send_message).with(
          hash_including(text: satisfy { |text| text.include?('Неизвестная команда') && text.include?('/help') })
        )
      end
    end
  end
end
