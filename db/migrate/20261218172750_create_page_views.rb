class CreatePageViews < ActiveRecord::Migration[8.1]
  def change
    create_table :page_views do |t|
      t.string :page
      t.string :token
      t.string :visitor_id
      t.string :session_id
      t.string :referrer_host
      t.string :device
      t.string :visitor_os
      t.string :last_section
      t.integer :max_depth, null: false, default: 0
      t.integer :engaged_ms, null: false, default: 0

      t.timestamps
    end
    add_index :page_views, [ :page, :created_at ]
    add_index :page_views, :page
    add_index :page_views, :token, unique: true
    add_index :page_views, :visitor_id
  end
end
