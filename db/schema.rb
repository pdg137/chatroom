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

ActiveRecord::Schema[8.0].define(version: 2025_02_05_132000) do
  create_table "chat_lines", force: :cascade do |t|
    t.integer "room_id", null: false
    t.text "message", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["room_id", "created_at"], name: "index_chat_lines_on_room_id_and_created_at"
    t.index ["room_id"], name: "index_chat_lines_on_room_id"
  end

  create_table "notification_subscriptions", force: :cascade do |t|
    t.integer "room_id", null: false
    t.text "endpoint", null: false
    t.text "p256dh_key", null: false
    t.text "auth_key", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "client_identifier"
    t.boolean "focused", default: false, null: false
    t.index ["client_identifier"], name: "index_notification_subscriptions_on_client_identifier"
    t.index ["endpoint"], name: "index_notification_subscriptions_on_endpoint", unique: true
    t.index ["room_id"], name: "index_notification_subscriptions_on_room_id"
  end

  create_table "rooms", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "secret_key", null: false
    t.index ["secret_key"], name: "index_rooms_on_secret_key", unique: true
  end

  add_foreign_key "chat_lines", "rooms"
  add_foreign_key "notification_subscriptions", "rooms"
end
