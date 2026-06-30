# frozen_string_literal: true

class CreatePartners < ActiveRecord::Migration[7.1]
  def change
    create_table :partners, id: :uuid do |t|
      # Basic info
      t.string :company_name, null: false
      t.string :website
      t.string :inn # ИНН для верификации
      t.text :description

      # Contact info
      t.string :contact_email, null: false
      t.string :contact_phone
      t.string :telegram_id
      t.string :telegram_username

      # Business info
      t.integer :partner_type, default: 0, null: false # enum: owner, marketing, self_employed
      t.decimal :collaboration_budget, precision: 12, scale: 2
      t.integer :level, default: 0, null: false # enum: local, city, federal, global

      # Verification & Status
      t.boolean :verified, default: false, null: false
      t.datetime :verified_at
      t.boolean :active, default: true, null: false

      # Gamification
      t.decimal :rating, precision: 3, scale: 2, default: 0.0
      t.integer :chips_count, default: 0, null: false
      t.integer :completed_collaborations_count, default: 0
      t.integer :total_collaborations_count, default: 0

      # Auth (Devise)
      t.string :encrypted_password, null: false, default: ''
      t.string :reset_password_token
      t.datetime :reset_password_sent_at
      t.datetime :remember_created_at
      t.integer :sign_in_count, default: 0, null: false
      t.datetime :current_sign_in_at
      t.datetime :last_sign_in_at
      t.string :current_sign_in_ip
      t.string :last_sign_in_ip
      t.string :jti, null: false

      t.timestamps
    end

    add_index :partners, :contact_email, unique: true
    add_index :partners, :telegram_id, unique: true, where: 'telegram_id IS NOT NULL'
    add_index :partners, :inn, unique: true, where: 'inn IS NOT NULL'
    add_index :partners, :jti, unique: true
    add_index :partners, :reset_password_token, unique: true
    add_index :partners, :partner_type
    add_index :partners, :level
    add_index :partners, :verified
    add_index :partners, :active
    add_index :partners, :rating
  end
end
