# frozen_string_literal: true

class AddBlockedPartnerIdsToGameSessions < ActiveRecord::Migration[7.1]
  def change
    add_column :game_sessions, :blocked_partner_ids, :jsonb, default: [], null: false
  end
end
