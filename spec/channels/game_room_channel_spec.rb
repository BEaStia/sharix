# frozen_string_literal: true

require 'rails_helper'

RSpec.describe GameRoomChannel, type: :channel do
  it 'streams from the game room stream when session id is present' do
    subscribe(session_id: 'room-123')

    expect(subscription).to be_confirmed
    expect(subscription).to have_stream_from('game_room_room-123')
  end

  it 'rejects subscriptions without a session id' do
    subscribe(session_id: '')

    expect(subscription).to be_rejected
  end
end
