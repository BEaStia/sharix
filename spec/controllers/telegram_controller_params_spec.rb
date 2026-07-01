# frozen_string_literal: true

require 'spec_helper'
require_relative '../../config/environment'

RSpec.describe Api::V1::TelegramController do
  subject(:filtered_params) do
    controller = described_class.new
    allow(controller).to receive(:params).and_return(ActionController::Parameters.new(payload))
    controller.send(:telegram_params)
  end

  let(:payload) do
    {
      update_id: 123,
      message: {
        message_id: 456,
        date: 1_717_171_717,
        text: '/start',
        from: { id: 789, username: 'not-needed' },
        chat: { id: 789, type: 'private' }
      },
      unexpected: { admin: true }
    }
  end

  it 'retains only fields consumed by TelegramBotService' do
    expect(filtered_params).to eq(
      'update_id' => 123,
      'message' => {
        'message_id' => 456,
        'date' => 1_717_171_717,
        'text' => '/start',
        'from' => { 'id' => 789 },
        'chat' => { 'id' => 789 }
      }
    )
  end
end
