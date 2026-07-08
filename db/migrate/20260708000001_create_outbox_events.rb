# frozen_string_literal: true

# Durable side-effect queue for events that must be delivered after DB state changes.
class CreateOutboxEvents < ActiveRecord::Migration[7.2]
  def change
    create_table :outbox_events, id: :uuid do |table|
      table.string :event_type, null: false
      table.string :aggregate_type, null: false
      table.uuid :aggregate_id, null: false
      table.jsonb :payload, null: false, default: {}
      table.string :status, null: false, default: 'pending'
      table.integer :attempts_count, null: false, default: 0
      table.datetime :available_at, null: false, default: -> { 'CURRENT_TIMESTAMP' }
      table.datetime :delivered_at
      table.text :last_error
      table.timestamps
    end

    add_index :outbox_events, %i[status available_at]
    add_index :outbox_events, %i[aggregate_type aggregate_id]
    add_index :outbox_events, :event_type
  end
end
