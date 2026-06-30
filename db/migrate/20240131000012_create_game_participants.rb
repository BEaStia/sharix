# frozen_string_literal: true

class CreateGameParticipants < ActiveRecord::Migration[7.1]
  def change
    create_table :game_participants, id: :uuid do |t|
      t.references :game_session, null: false, foreign_key: true, type: :uuid
      t.references :partner, null: false, foreign_key: true, type: :uuid

      t.integer :position, default: 1, null: false # Позиция на поле (1-40)
      t.integer :chips, default: 0, null: false # Заработанные фишки в игре
      t.integer :current_level, default: 0, null: false # enum: local, city, federal, global
      t.integer :turn_order, null: false # Порядок хода
      t.boolean :is_current_turn, default: false

      t.timestamps
    end

    add_index :game_participants, %i[game_session_id partner_id], unique: true
    add_index :game_participants, %i[game_session_id turn_order]
  end
end
