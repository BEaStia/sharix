# frozen_string_literal: true

class CreateNiches < ActiveRecord::Migration[7.1]
  def change
    create_table :niches, id: :uuid do |t|
      t.string :name, null: false
      t.text :description
      t.integer :level, default: 0, null: false # enum: local, city, federal, global
      t.uuid :parent_id
      t.integer :position, default: 0

      t.timestamps
    end

    add_index :niches, :name
    add_index :niches, :level
    add_index :niches, :parent_id
    add_foreign_key :niches, :niches, column: :parent_id
  end
end
