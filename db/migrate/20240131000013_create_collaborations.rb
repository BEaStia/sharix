# frozen_string_literal: true

class CreateCollaborations < ActiveRecord::Migration[7.1]
  def change
    create_table :collaborations, id: :uuid do |t|
      t.references :initiator, null: false, foreign_key: { to_table: :partners }, type: :uuid
      t.references :target, foreign_key: { to_table: :partners }, type: :uuid
      t.references :card, foreign_key: true, type: :uuid
      t.references :quest, foreign_key: true, type: :uuid
      t.references :game_session, foreign_key: true, type: :uuid

      t.string :title, null: false
      t.text :description
      t.jsonb :hypotheses, default: [] # [{title: "", description: ""}]

      # Status: draft, proposed, negotiating, agreed, completed, rejected
      t.integer :status, default: 0, null: false

      # ROI
      t.decimal :estimated_roi, precision: 8, scale: 2
      t.decimal :actual_roi, precision: 8, scale: 2
      t.jsonb :roi_calculation, default: {} # Детали расчета

      # Agreement
      t.text :agreement_text
      t.datetime :agreed_at
      t.datetime :completed_at

      t.integer :round # Раунд игры, в котором создана

      t.timestamps
    end

    add_index :collaborations, :status
    add_index :collaborations, %i[game_session_id round]
  end
end
