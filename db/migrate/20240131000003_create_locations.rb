# frozen_string_literal: true

class CreateLocations < ActiveRecord::Migration[7.1]
  def change
    create_table :locations, id: :uuid do |t|
      t.string :name, null: false
      t.integer :location_type, default: 0, null: false # enum: city, region, country, global
      t.uuid :parent_id
      t.decimal :latitude, precision: 10, scale: 6
      t.decimal :longitude, precision: 10, scale: 6

      t.timestamps
    end

    add_index :locations, :name
    add_index :locations, :location_type
    add_index :locations, :parent_id
    add_foreign_key :locations, :locations, column: :parent_id
  end
end
