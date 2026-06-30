# frozen_string_literal: true

class CreatePartnerNiches < ActiveRecord::Migration[7.1]
  def change
    create_table :partner_niches, id: :uuid do |t|
      t.references :partner, null: false, foreign_key: true, type: :uuid
      t.references :niche, null: false, foreign_key: true, type: :uuid
      t.boolean :primary, default: false

      t.timestamps
    end

    add_index :partner_niches, %i[partner_id niche_id], unique: true
  end
end
