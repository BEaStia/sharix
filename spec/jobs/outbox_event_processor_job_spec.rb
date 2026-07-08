# frozen_string_literal: true

require 'rails_helper'

RSpec.describe OutboxEventProcessorJob do
  around do |example|
    previous_adapter = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :test
    example.run
  ensure
    ActiveJob::Base.queue_adapter = previous_adapter
  end

  it 'delivers pending game room broadcasts and marks the event delivered' do
    event = OutboxEvent.create!(
      event_type: 'game_room.broadcast',
      aggregate_type: 'GameSession',
      aggregate_id: SecureRandom.uuid,
      payload: {
        stream: 'game_room_123',
        event: 'room_updated',
        message: 'snapshot ready',
        meta: { round: 2 },
        room: { id: '123' }
      }
    )

    expect(ActionCable.server).to receive(:broadcast).with(
      'game_room_123',
      {
        'event' => 'room_updated',
        'message' => 'snapshot ready',
        'meta' => { 'round' => 2 },
        'room' => { 'id' => '123' }
      }
    )

    described_class.perform_now(event.id)

    expect(event.reload.status).to eq('delivered')
    expect(event.delivered_at).to be_present
    expect(event.attempts_count).to eq(1)
    expect(event.last_error).to be_nil
  end

  it 'records failed delivery metadata before retrying' do
    event = OutboxEvent.create!(
      event_type: 'game_room.broadcast',
      aggregate_type: 'GameSession',
      aggregate_id: SecureRandom.uuid,
      payload: {
        stream: 'game_room_123',
        event: 'room_updated',
        message: 'snapshot ready',
        meta: {},
        room: { id: '123' }
      }
    )

    allow(ActionCable.server).to receive(:broadcast).and_raise(StandardError, 'redis down')

    described_class.perform_now(event.id)

    expect(event.reload.status).to eq('failed')
    expect(event.attempts_count).to eq(1)
    expect(event.last_error).to eq('redis down')
  end
end
