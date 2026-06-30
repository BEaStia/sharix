# frozen_string_literal: true

class CreatePartnerKpis < ActiveRecord::Migration[7.1]
  def change
    create_table :partner_kpis, id: :uuid do |t|
      t.references :partner, null: false, foreign_key: true, type: :uuid

      t.decimal :average_check, precision: 12, scale: 2 # Средний чек
      t.decimal :nps_score, precision: 5, scale: 2 # NPS (0-100)
      t.integer :deal_cycle_days # Скорость цикла сделки
      t.integer :monthly_clients # Клиентов в месяц
      t.decimal :conversion_rate, precision: 5, scale: 2 # Конверсия (%)
      t.integer :audience_reach # Охват аудитории

      t.datetime :recorded_at, null: false

      t.timestamps
    end

    add_index :partner_kpis, %i[partner_id recorded_at]
  end
end
