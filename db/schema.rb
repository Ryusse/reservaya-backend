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

ActiveRecord::Schema[8.1].define(version: 2026_11_30_000001) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pgcrypto"

  create_table "notifications", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "reservation_id", null: false
    t.string "kind", null: false
    t.string "title", null: false
    t.text "body", null: false
    t.string "code", null: false
    t.datetime "read_at"
    t.datetime "scheduled_for"
    t.boolean "sent", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kind", "sent", "scheduled_for"], name: "index_notifications_on_kind_and_sent_and_scheduled_for"
    t.index ["reservation_id", "kind"], name: "index_notifications_on_reservation_id_and_kind", unique: true
    t.index ["reservation_id"], name: "index_notifications_on_reservation_id"
    t.index ["user_id", "read_at"], name: "index_notifications_on_user_id_and_read_at"
    t.index ["user_id"], name: "index_notifications_on_user_id"
  end

  create_table "reservations", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.date "date", null: false
    t.time "end_time", null: false
    t.integer "seats_reserved", default: 1, null: false
    t.bigint "space_id", null: false
    t.time "start_time", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["date", "status"], name: "index_reservations_on_date_and_status"
    t.index ["space_id", "date", "status"], name: "index_reservations_on_space_id_and_date_and_status"
    t.index ["space_id"], name: "index_reservations_on_space_id"
    t.index ["user_id"], name: "index_reservations_on_user_id"
  end

  create_table "spaces", force: :cascade do |t|
    t.integer "capacity"
    t.datetime "created_at", null: false
    t.time "end_time"
    t.string "location"
    t.string "name"
    t.integer "space_type", default: 0, null: false
    t.time "start_time"
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.check_constraint "capacity > 0", name: "capacity_positive"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email"
    t.string "name"
    t.string "password_digest"
    t.integer "role"
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "notifications", "reservations"
  add_foreign_key "notifications", "users"
  add_foreign_key "reservations", "spaces"
  add_foreign_key "reservations", "users"
end
