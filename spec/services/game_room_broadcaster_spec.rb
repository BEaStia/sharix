# frozen_string_literal: true

require 'rails_helper'

RSpec.describe GameRoomBroadcaster do
  it 'broadcasts the current room snapshot to the session stream' do
    freeze_time do
      moderator = create(:partner, :complete, company_name: 'Moderator Studio')
      joiner = create(:partner, :complete, company_name: 'Guest Studio')
      session = create(:game_session, moderator: moderator)
      session.add_participant(moderator)
      session.add_participant(joiner)
      session.start_game!
      session.current_participant.update!(position: 18)
      session.update!(current_turn_started_at: Time.current)

      expect(ActionCable.server).to receive(:broadcast).with(
        "game_room_#{session.id}",
        hash_including(
          event: 'room_updated',
          message: 'snapshot ready',
          meta: { round: 2 },
          room: hash_including(
            id: session.id,
            current_turn: hash_including(
              time_limit_seconds: 120,
              seconds_left: 120
            )
          )
        )
      )

      described_class.call(session, message: 'snapshot ready', meta: { round: 2 })
    end
  end
end
