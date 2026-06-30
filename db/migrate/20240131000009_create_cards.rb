# frozen_string_literal: true

class CreateCards < ActiveRecord::Migration[7.1]
  def change
    create_table :cards, id: :uuid do |t|
      t.string :name, null: false
      t.text :description
      t.integer :level, default: 0, null: false # enum: local, city, federal, global
      t.references :niche, foreign_key: true, type: :uuid
      t.string :image_url
      t.boolean :special, default: false # Специальная карточка
      t.string :special_type # neighbor_left, neighbor_right, moderator_choice, etc.

      t.timestamps
    end

    add_index :cards, :level
    add_index :cards, :special
  end
end
