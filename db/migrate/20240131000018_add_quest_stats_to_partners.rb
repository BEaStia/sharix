# frozen_string_literal: true

class AddQuestStatsToPartners < ActiveRecord::Migration[7.2]
  def change
    add_column :partners, :completed_quests_count, :integer, default: 0, null: false

    # Индекс для сортировки по активности
    add_index :partners, :completed_quests_count
  end
end
