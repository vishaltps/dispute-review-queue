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

ActiveRecord::Schema[8.1].define(version: 2026_01_31_102845) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "case_actions", force: :cascade do |t|
    t.string "action", null: false
    t.string "actor", null: false
    t.datetime "created_at", null: false
    t.jsonb "details", default: {}
    t.bigint "dispute_id", null: false
    t.text "note"
    t.datetime "updated_at", null: false
    t.index ["dispute_id", "created_at"], name: "index_case_actions_on_dispute_id_and_created_at"
    t.index ["dispute_id"], name: "index_case_actions_on_dispute_id"
  end

  create_table "charges", force: :cascade do |t|
    t.integer "amount_cents", null: false
    t.datetime "created_at", null: false
    t.string "currency", default: "usd", null: false
    t.string "external_id", null: false
    t.datetime "updated_at", null: false
    t.index ["external_id"], name: "index_charges_on_external_id", unique: true
  end

  create_table "disputes", force: :cascade do |t|
    t.integer "amount_cents", null: false
    t.bigint "charge_id", null: false
    t.datetime "closed_at"
    t.datetime "created_at", null: false
    t.string "currency", default: "usd", null: false
    t.string "external_id", null: false
    t.jsonb "external_payload", default: {}
    t.datetime "opened_at"
    t.string "status", default: "open", null: false
    t.datetime "updated_at", null: false
    t.index ["charge_id"], name: "index_disputes_on_charge_id"
    t.index ["closed_at"], name: "index_disputes_on_closed_at"
    t.index ["external_id"], name: "index_disputes_on_external_id", unique: true
    t.index ["opened_at"], name: "index_disputes_on_opened_at"
    t.index ["status"], name: "index_disputes_on_status"
  end

  create_table "evidences", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "dispute_id", null: false
    t.string "kind", null: false
    t.jsonb "metadata", default: {}
    t.datetime "updated_at", null: false
    t.index ["dispute_id"], name: "index_evidences_on_dispute_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "ip_address"
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.bigint "user_id", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.string "role", default: "read_only", null: false
    t.string "time_zone", default: "America/New_York", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
    t.index ["role"], name: "index_users_on_role"
  end

  create_table "webhook_events", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "error_message"
    t.string "event_type", null: false
    t.string "external_id", null: false
    t.datetime "occurred_at", null: false
    t.jsonb "payload", default: {}, null: false
    t.datetime "processed_at"
    t.string "status", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.index ["external_id", "event_type"], name: "index_webhook_events_on_external_id_and_event_type", unique: true
    t.index ["status"], name: "index_webhook_events_on_status"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "case_actions", "disputes"
  add_foreign_key "disputes", "charges"
  add_foreign_key "evidences", "disputes"
  add_foreign_key "sessions", "users"
end
