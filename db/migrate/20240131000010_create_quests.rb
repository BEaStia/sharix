# frozen_string_literal: true

class CreateQuests < ActiveRecord::Migration[7.1]
  def change
    create_table :quests, id: :uuid do |t|
      t.string :title, null: false
      t.text :description
      t.text :instructions

      # Quest type: collaboration, networking, unconventional
      t.integer :quest_type, default: 0, null: false

      t.integer :time_limit_minutes, default: 5
      t.integer :reward_chips, default: 1
      t.integer :difficulty, default: 0 # enum: easy, medium, hard

      t.boolean :active, default: true
      t.references :target_niche, foreign_key: { to_table: :niches }, type: :uuid

      t.timestamps
    end

    add_index :quests, :quest_type
    add_index :quests, :active
    add_index :quests, :difficulty
  end
end
