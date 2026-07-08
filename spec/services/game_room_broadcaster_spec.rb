# frozen_string_literal: true

require 'rails_helper'

RSpec.describe GameRoomBroadcaster do
  around do |example|
    previous_adapter = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :test
    example.run
  ensure
    ActiveJob::Base.queue_adapter = previous_adapter
  end

  it 'stores a durable outbox event and enqueues delivery' do
    freeze_time do
      moderator = create(:partner, :complete, company_name: 'Moderator Studio')
      joiner = create(:partner, :complete, company_name: 'Guest Studio')
      session = create(:game_session, moderator: moderator)
      session.add_participant(moderator)
      session.add_participant(joiner)
      session.start_game!
      session.current_participant.update!(position: 18)
      session.update!(current_turn_started_at: Time.current)

      expect do
        described_class.call(session, message: 'snapshot ready', meta: { round: 2 })
      end.to change(OutboxEvent, :count).by(1)

      event = OutboxEvent.last
      expect(OutboxEventProcessorJob).to have_been_enqueued.with(event.id)
      expect(event).to have_attributes(
        event_type: 'game_room.broadcast',
        aggregate_type: 'GameSession',
        aggregate_id: session.id,
        status: 'pending',
        attempts_count: 0
      )
      expect(event.payload).to include(
        'stream' => "game_room_#{session.id}",
        'event' => 'room_updated',
        'message' => 'snapshot ready',
        'meta' => { 'round' => 2 },
        'room' => hash_including(
          'id' => session.id,
          'current_turn' => hash_including(
            'time_limit_seconds' => 120,
            'seconds_left' => 120
          )
        )
      )
    end
  end
end
