# frozen_string_literal: true

class CreatePartnerQuests < ActiveRecord::Migration[7.1]
  def change
    create_table :partner_quests, id: :uuid do |t|
      t.references :partner, null: false, foreign_key: true, type: :uuid
      t.references :quest, null: false, foreign_key: true, type: :uuid
      t.references :assigned_partner, foreign_key: { to_table: :partners }, type: :uuid
      t.references :assigned_card, foreign_key: { to_table: :cards }, type: :uuid

      t.integer :status, default: 0, null: false # enum: assigned, in_progress, completed, failed
      t.text :response # Ответ партнера
      t.jsonb :hypotheses, default: [] # Гипотезы для unconventional квеста
      t.integer :chips_earned, default: 0

      t.datetime :started_at
      t.datetime :completed_at
      t.datetime :expires_at

      t.timestamps
    end

    add_index :partner_quests, :status
    add_index :partner_quests, %i[partner_id quest_id]
  end
end
