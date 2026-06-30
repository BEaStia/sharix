# frozen_string_literal: true

class CreateNicheComplementarities < ActiveRecord::Migration[7.1]
  def change
    create_table :niche_complementarities, id: :uuid do |t|
      t.references :niche, null: false, foreign_key: true, type: :uuid
      t.references :complementary_niche, null: false, foreign_key: { to_table: :niches }, type: :uuid

      t.decimal :compatibility_score, precision: 3, scale: 2, default: 0.5
      t.string :relationship # chain, synergy, cross_sell

      t.timestamps
    end

    add_index :niche_complementarities, %i[niche_id complementary_niche_id],
              unique: true, name: 'idx_niche_complementarity_unique'
  end
end
