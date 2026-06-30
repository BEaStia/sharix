# frozen_string_literal: true

class CreateServices < ActiveRecord::Migration[7.1]
  def change
    create_table :services, id: :uuid do |t|
      t.references :partner, null: false, foreign_key: true, type: :uuid
      t.references :niche, foreign_key: true, type: :uuid

      t.string :name, null: false
      t.text :description
      t.decimal :price_from, precision: 12, scale: 2
      t.decimal :price_to, precision: 12, scale: 2
      t.integer :duration_days # Цикл сделки в днях
      t.boolean :active, default: true

      t.timestamps
    end

    add_index :services, :name
    add_index :services, :active
  end
end
