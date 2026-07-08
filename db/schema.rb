# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.2].define(version: 2026_07_08_000002) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pgcrypto"
  enable_extension "plpgsql"
  enable_extension "uuid-ossp"

  create_table "admin_users", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "last_sign_in_ip"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_admin_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_admin_users_on_reset_password_token", unique: true
  end

  create_table "cards", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.text "description"
    t.integer "level", default: 0, null: false
    t.uuid "niche_id"
    t.string "image_url"
    t.boolean "special", default: false
    t.string "special_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "partner_example"
    t.text "collaboration_hint"
    t.index ["level"], name: "index_cards_on_level"
    t.index ["niche_id"], name: "index_cards_on_niche_id"
    t.index ["special"], name: "index_cards_on_special"
  end

  create_table "collaboration_votes", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "game_session_id", null: false
    t.uuid "voter_id", null: false
    t.uuid "collaboration_id", null: false
    t.integer "round", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["collaboration_id"], name: "index_collaboration_votes_on_collaboration_id"
    t.index ["game_session_id", "round", "voter_id"], name: "idx_votes_unique_per_round", unique: true
    t.index ["game_session_id"], name: "index_collaboration_votes_on_game_session_id"
    t.index ["voter_id"], name: "index_collaboration_votes_on_voter_id"
  end

  create_table "collaborations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "initiator_id", null: false
    t.uuid "target_id"
    t.uuid "card_id"
    t.uuid "quest_id"
    t.uuid "game_session_id"
    t.string "title", null: false
    t.text "description"
    t.jsonb "hypotheses", default: []
    t.integer "status", default: 0, null: false
    t.decimal "estimated_roi", precision: 8, scale: 2
    t.decimal "actual_roi", precision: 8, scale: 2
    t.jsonb "roi_calculation", default: {}
    t.text "agreement_text"
    t.datetime "agreed_at"
    t.datetime "completed_at"
    t.integer "round"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "agreement_signed", default: false
    t.datetime "agreement_signed_at"
    t.jsonb "agreement_confirmations", default: {}, null: false
    t.index ["card_id"], name: "index_collaborations_on_card_id"
    t.index ["game_session_id", "round"], name: "index_collaborations_on_game_session_id_and_round"
    t.index ["game_session_id"], name: "index_collaborations_on_game_session_id"
    t.index ["initiator_id"], name: "index_collaborations_on_initiator_id"
    t.index ["quest_id"], name: "index_collaborations_on_quest_id"
    t.index ["status"], name: "index_collaborations_on_status"
    t.index ["target_id"], name: "index_collaborations_on_target_id"
  end

  create_table "game_participants", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "game_session_id", null: false
    t.uuid "partner_id", null: false
    t.integer "position", default: 1, null: false
    t.integer "chips", default: 0, null: false
    t.integer "current_level", default: 0, null: false
    t.integer "turn_order", null: false
    t.boolean "is_current_turn", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "drawn_card_ids", default: []
    t.integer "extra_turns", default: 0, null: false
    t.index ["game_session_id", "partner_id"], name: "index_game_participants_on_game_session_id_and_partner_id", unique: true
    t.index ["game_session_id", "turn_order"], name: "index_game_participants_on_game_session_id_and_turn_order"
    t.index ["game_session_id"], name: "index_game_participants_on_game_session_id"
    t.index ["partner_id"], name: "index_game_participants_on_partner_id"
  end

  create_table "game_sessions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name"
    t.integer "status", default: 0, null: false
    t.integer "current_round", default: 0
    t.integer "max_rounds", default: 10
    t.integer "max_participants", default: 8
    t.uuid "moderator_id"
    t.string "join_code", null: false
    t.datetime "started_at"
    t.datetime "finished_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "is_final_round", default: false
    t.datetime "final_round_started_at"
    t.datetime "current_turn_started_at"
    t.jsonb "blocked_partner_ids", default: [], null: false
    t.index ["join_code"], name: "index_game_sessions_on_join_code", unique: true
    t.index ["moderator_id"], name: "index_game_sessions_on_moderator_id"
    t.index ["status"], name: "index_game_sessions_on_status"
  end

  create_table "llm_usage_events", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "partner_id", null: false
    t.string "provider", null: false
    t.string "model"
    t.string "status", null: false
    t.integer "token_budget", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["partner_id", "created_at"], name: "index_llm_usage_events_on_partner_id_and_created_at"
    t.index ["partner_id"], name: "index_llm_usage_events_on_partner_id"
  end

  create_table "locations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.integer "location_type", default: 0, null: false
    t.uuid "parent_id"
    t.decimal "latitude", precision: 10, scale: 6
    t.decimal "longitude", precision: 10, scale: 6
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["location_type"], name: "index_locations_on_location_type"
    t.index ["name"], name: "index_locations_on_name"
    t.index ["parent_id"], name: "index_locations_on_parent_id"
  end

  create_table "niche_complementarities", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "niche_id", null: false
    t.uuid "complementary_niche_id", null: false
    t.decimal "compatibility_score", precision: 3, scale: 2, default: "0.5"
    t.string "relationship"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["complementary_niche_id"], name: "index_niche_complementarities_on_complementary_niche_id"
    t.index ["niche_id", "complementary_niche_id"], name: "idx_niche_complementarity_unique", unique: true
    t.index ["niche_id"], name: "index_niche_complementarities_on_niche_id"
  end

  create_table "niches", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.text "description"
    t.integer "level", default: 0, null: false
    t.uuid "parent_id"
    t.integer "position", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["level"], name: "index_niches_on_level"
    t.index ["name"], name: "index_niches_on_name"
    t.index ["parent_id"], name: "index_niches_on_parent_id"
  end

  create_table "outbox_events", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "event_type", null: false
    t.string "aggregate_type", null: false
    t.uuid "aggregate_id", null: false
    t.jsonb "payload", default: {}, null: false
    t.string "status", default: "pending", null: false
    t.integer "attempts_count", default: 0, null: false
    t.datetime "available_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "delivered_at"
    t.text "last_error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["aggregate_type", "aggregate_id"], name: "index_outbox_events_on_aggregate_type_and_aggregate_id"
    t.index ["event_type"], name: "index_outbox_events_on_event_type"
    t.index ["status", "available_at"], name: "index_outbox_events_on_status_and_available_at"
  end

  create_table "partner_kpis", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "partner_id", null: false
    t.decimal "average_check", precision: 12, scale: 2
    t.decimal "nps_score", precision: 5, scale: 2
    t.integer "deal_cycle_days"
    t.integer "monthly_clients"
    t.decimal "conversion_rate", precision: 5, scale: 2
    t.integer "audience_reach"
    t.datetime "recorded_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["partner_id", "recorded_at"], name: "index_partner_kpis_on_partner_id_and_recorded_at"
    t.index ["partner_id"], name: "index_partner_kpis_on_partner_id"
  end

  create_table "partner_locations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "partner_id", null: false
    t.uuid "location_id", null: false
    t.boolean "primary", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["location_id"], name: "index_partner_locations_on_location_id"
    t.index ["partner_id", "location_id"], name: "index_partner_locations_on_partner_id_and_location_id", unique: true
    t.index ["partner_id"], name: "index_partner_locations_on_partner_id"
  end

  create_table "partner_niches", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "partner_id", null: false
    t.uuid "niche_id", null: false
    t.boolean "primary", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["niche_id"], name: "index_partner_niches_on_niche_id"
    t.index ["partner_id", "niche_id"], name: "index_partner_niches_on_partner_id_and_niche_id", unique: true
    t.index ["partner_id"], name: "index_partner_niches_on_partner_id"
  end

  create_table "partner_quests", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "partner_id", null: false
    t.uuid "quest_id", null: false
    t.uuid "assigned_partner_id"
    t.uuid "assigned_card_id"
    t.integer "status", default: 0, null: false
    t.text "response"
    t.jsonb "hypotheses", default: []
    t.integer "chips_earned", default: 0
    t.datetime "started_at"
    t.datetime "completed_at"
    t.datetime "expires_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["assigned_card_id"], name: "index_partner_quests_on_assigned_card_id"
    t.index ["assigned_partner_id"], name: "index_partner_quests_on_assigned_partner_id"
    t.index ["partner_id", "quest_id"], name: "index_partner_quests_on_partner_id_and_quest_id"
    t.index ["partner_id"], name: "index_partner_quests_on_partner_id"
    t.index ["quest_id"], name: "index_partner_quests_on_quest_id"
    t.index ["status"], name: "index_partner_quests_on_status"
  end

  create_table "partners", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "company_name", null: false
    t.string "website"
    t.string "inn"
    t.text "description"
    t.string "contact_email", null: false
    t.string "contact_phone"
    t.string "telegram_id"
    t.string "telegram_username"
    t.integer "partner_type", default: 0, null: false
    t.decimal "collaboration_budget", precision: 12, scale: 2
    t.integer "level", default: 0, null: false
    t.boolean "verified", default: false, null: false
    t.datetime "verified_at"
    t.boolean "active", default: true, null: false
    t.decimal "rating", precision: 3, scale: 2, default: "0.0"
    t.integer "chips_count", default: 0, null: false
    t.integer "completed_collaborations_count", default: 0
    t.integer "total_collaborations_count", default: 0
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "last_sign_in_ip"
    t.string "jti", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "completed_quests_count", default: 0, null: false
    t.datetime "llm_consent_at"
    t.index ["active"], name: "index_partners_on_active"
    t.index ["completed_quests_count"], name: "index_partners_on_completed_quests_count"
    t.index ["contact_email"], name: "index_partners_on_contact_email", unique: true
    t.index ["inn"], name: "index_partners_on_inn", unique: true, where: "(inn IS NOT NULL)"
    t.index ["jti"], name: "index_partners_on_jti", unique: true
    t.index ["level"], name: "index_partners_on_level"
    t.index ["partner_type"], name: "index_partners_on_partner_type"
    t.index ["rating"], name: "index_partners_on_rating"
    t.index ["reset_password_token"], name: "index_partners_on_reset_password_token", unique: true
    t.index ["telegram_id"], name: "index_partners_on_telegram_id", unique: true, where: "(telegram_id IS NOT NULL)"
    t.index ["verified"], name: "index_partners_on_verified"
  end

  create_table "quests", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "title", null: false
    t.text "description"
    t.text "instructions"
    t.integer "quest_type", default: 0, null: false
    t.integer "time_limit_minutes", default: 5
    t.integer "reward_chips", default: 1
    t.integer "difficulty", default: 0
    t.boolean "active", default: true
    t.uuid "target_niche_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_quests_on_active"
    t.index ["difficulty"], name: "index_quests_on_difficulty"
    t.index ["quest_type"], name: "index_quests_on_quest_type"
    t.index ["target_niche_id"], name: "index_quests_on_target_niche_id"
  end

  create_table "services", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "partner_id", null: false
    t.uuid "niche_id"
    t.string "name", null: false
    t.text "description"
    t.decimal "price_from", precision: 12, scale: 2
    t.decimal "price_to", precision: 12, scale: 2
    t.integer "duration_days"
    t.boolean "active", default: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_services_on_active"
    t.index ["name"], name: "index_services_on_name"
    t.index ["niche_id"], name: "index_services_on_niche_id"
    t.index ["partner_id"], name: "index_services_on_partner_id"
  end

  add_foreign_key "cards", "niches"
  add_foreign_key "collaboration_votes", "collaborations"
  add_foreign_key "collaboration_votes", "game_sessions"
  add_foreign_key "collaboration_votes", "partners", column: "voter_id"
  add_foreign_key "collaborations", "cards"
  add_foreign_key "collaborations", "game_sessions"
  add_foreign_key "collaborations", "partners", column: "initiator_id"
  add_foreign_key "collaborations", "partners", column: "target_id"
  add_foreign_key "collaborations", "quests"
  add_foreign_key "game_participants", "game_sessions"
  add_foreign_key "game_participants", "partners"
  add_foreign_key "game_sessions", "partners", column: "moderator_id"
  add_foreign_key "llm_usage_events", "partners"
  add_foreign_key "locations", "locations", column: "parent_id"
  add_foreign_key "niche_complementarities", "niches"
  add_foreign_key "niche_complementarities", "niches", column: "complementary_niche_id"
  add_foreign_key "niches", "niches", column: "parent_id"
  add_foreign_key "partner_kpis", "partners"
  add_foreign_key "partner_locations", "locations"
  add_foreign_key "partner_locations", "partners"
  add_foreign_key "partner_niches", "niches"
  add_foreign_key "partner_niches", "partners"
  add_foreign_key "partner_quests", "cards", column: "assigned_card_id"
  add_foreign_key "partner_quests", "partners"
  add_foreign_key "partner_quests", "partners", column: "assigned_partner_id"
  add_foreign_key "partner_quests", "quests"
  add_foreign_key "quests", "niches", column: "target_niche_id"
  add_foreign_key "services", "niches"
  add_foreign_key "services", "partners"
end
