# frozen_string_literal: true

class GameRoomBroadcaster < ApplicationService
  def initialize(game_session, event: 'room_updated', message: nil, meta: {})
    @game_session = game_session
    @event = event
    @message = message
    @meta = meta
  end

  def call
    event = OutboxEvent.create!(
      event_type: 'game_room.broadcast',
      aggregate_type: 'GameSession',
      aggregate_id: @game_session.id,
      payload: {
        stream: stream_name,
        **payload
      }
    )

    OutboxEventProcessorJob.perform_later(event.id)
    event
  end

  private

  def payload
    {
      event: @event,
      message: @message,
      meta: @meta,
      room: GameRoomSnapshot.call(@game_session)
    }
  end

  def stream_name
    "game_room_#{@game_session.id}"
  end
end
