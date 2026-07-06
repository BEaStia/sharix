# frozen_string_literal: true

# Stores no prompt or response content; only metadata needed for cost control.
class CreateLlmUsageEvents < ActiveRecord::Migration[7.2]
  def change
    create_table :llm_usage_events, id: :uuid do |table|
      table.references :partner, null: false, foreign_key: true, type: :uuid
      table.string :provider, null: false
      table.string :model
      table.string :status, null: false
      table.integer :token_budget, null: false
      table.timestamps
    end

    add_index :llm_usage_events, %i[partner_id created_at]
  end
end
