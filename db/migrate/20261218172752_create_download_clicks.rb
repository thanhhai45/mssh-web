class CreateDownloadClicks < ActiveRecord::Migration[8.1]
  def change
    create_table :download_clicks do |t|
      t.references :release_asset, null: false, foreign_key: true
      t.string :version
      t.string :os
      t.string :arch
      t.string :file_name
      t.string :visitor_id
      t.string :visitor_os
      t.string :source

      t.timestamps
    end
    add_index :download_clicks, :created_at
    add_index :download_clicks, :version
    add_index :download_clicks, :os
  end
end
