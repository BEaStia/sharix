# frozen_string_literal: true

# Delivers durable outbox side effects.
class OutboxEventProcessorJob < ApplicationJob
  queue_as :default

  def perform(outbox_event_id)
    event = OutboxEvent.find(outbox_event_id)
    return if event.status == 'delivered'

    event.mark_processing!
    deliver(event)
    event.mark_delivered!
  rescue StandardError => e
    event&.mark_failed!(e)
    raise
  end

  private

  def deliver(event)
    case event.event_type
    when 'game_room.broadcast'
      deliver_game_room_broadcast(event.payload)
    else
      raise ArgumentError, "Unsupported outbox event type: #{event.event_type}"
    end
  end

  def deliver_game_room_broadcast(payload)
    ActionCable.server.broadcast(
      payload.fetch('stream'),
      {
        'event' => payload['event'],
        'message' => payload['message'],
        'meta' => payload['meta'] || {},
        'room' => payload.fetch('room')
      }
    )
  end
end
