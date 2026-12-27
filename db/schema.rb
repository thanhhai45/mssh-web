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

ActiveRecord::Schema[8.1].define(version: 2026_12_26_110000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "download_clicks", force: :cascade do |t|
    t.bigint "release_asset_id", null: false
    t.string "version"
    t.string "os"
    t.string "arch"
    t.string "file_name"
    t.string "visitor_id"
    t.string "visitor_os"
    t.string "source"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_download_clicks_on_created_at"
    t.index ["os"], name: "index_download_clicks_on_os"
    t.index ["release_asset_id"], name: "index_download_clicks_on_release_asset_id"
    t.index ["version"], name: "index_download_clicks_on_version"
  end

  create_table "feedbacks", force: :cascade do |t|
    t.string "name"
    t.string "email"
    t.integer "rating", null: false
    t.string "category"
    t.text "message", null: false
    t.string "os"
    t.string "app_version"
    t.string "status", default: "new", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "share_consent", default: false, null: false
    t.boolean "published", default: false, null: false
  end

  create_table "page_views", force: :cascade do |t|
    t.string "page"
    t.string "token"
    t.string "visitor_id"
    t.string "session_id"
    t.string "referrer_host"
    t.string "device"
    t.string "visitor_os"
    t.string "last_section"
    t.integer "max_depth", default: 0, null: false
    t.integer "engaged_ms", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["page", "created_at"], name: "index_page_views_on_page_and_created_at"
    t.index ["page"], name: "index_page_views_on_page"
    t.index ["token"], name: "index_page_views_on_token", unique: true
    t.index ["visitor_id"], name: "index_page_views_on_visitor_id"
  end

  create_table "release_assets", force: :cascade do |t|
    t.bigint "release_id", null: false
    t.string "os", null: false
    t.string "arch"
    t.string "label"
    t.string "note"
    t.string "file_name", null: false
    t.decimal "size_mb"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["release_id"], name: "index_release_assets_on_release_id"
  end

  create_table "releases", force: :cascade do |t|
    t.string "version", null: false
    t.date "released_on"
    t.string "title"
    t.text "summary"
    t.text "notes"
    t.boolean "published", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["version"], name: "index_releases_on_version", unique: true
  end

  create_table "section_views", force: :cascade do |t|
    t.bigint "page_view_id", null: false
    t.string "section"
    t.integer "position"
    t.integer "dwell_ms", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["page_view_id", "section"], name: "index_section_views_on_page_view_id_and_section", unique: true
    t.index ["page_view_id"], name: "index_section_views_on_page_view_id"
    t.index ["section"], name: "index_section_views_on_section"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "download_clicks", "release_assets"
  add_foreign_key "release_assets", "releases"
  add_foreign_key "section_views", "page_views"
end
