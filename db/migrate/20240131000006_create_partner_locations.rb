# frozen_string_literal: true

class CreatePartnerLocations < ActiveRecord::Migration[7.1]
  def change
    create_table :partner_locations, id: :uuid do |t|
      t.references :partner, null: false, foreign_key: true, type: :uuid
      t.references :location, null: false, foreign_key: true, type: :uuid
      t.boolean :primary, default: false

      t.timestamps
    end

    add_index :partner_locations, %i[partner_id location_id], unique: true
  end
end
