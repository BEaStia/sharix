# frozen_string_literal: true

class CreateGameSessions < ActiveRecord::Migration[7.1]
  def change
    create_table :game_sessions, id: :uuid do |t|
      t.string :name
      t.integer :status, default: 0, null: false # enum: waiting, active, voting, finished
      t.integer :current_round, default: 0
      t.integer :max_rounds, default: 10
      t.integer :max_participants, default: 8

      t.references :moderator, foreign_key: { to_table: :partners }, type: :uuid
      t.string :join_code, null: false

      t.datetime :started_at
      t.datetime :finished_at

      t.timestamps
    end

    add_index :game_sessions, :status
    add_index :game_sessions, :join_code, unique: true
  end
end
