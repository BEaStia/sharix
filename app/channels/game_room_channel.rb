# frozen_string_literal: true

class GameRoomChannel < ApplicationCable::Channel
  def subscribed
    return reject unless session_id.present?

    stream_from stream_name
  end

  private

  def session_id
    params[:session_id].to_s
  end

  def stream_name
    "game_room_#{session_id}"
  end
end
