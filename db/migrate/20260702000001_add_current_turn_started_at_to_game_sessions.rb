# frozen_string_literal: true

class AddCurrentTurnStartedAtToGameSessions < ActiveRecord::Migration[7.1]
  def change
    add_column :game_sessions, :current_turn_started_at, :datetime
  end
end
