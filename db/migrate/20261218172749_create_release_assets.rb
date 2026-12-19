class CreateReleaseAssets < ActiveRecord::Migration[8.1]
  def change
    create_table :release_assets do |t|
      t.references :release, null: false, foreign_key: true
      t.string :os, null: false
      t.string :arch
      t.string :label
      t.string :note
      t.string :file_name, null: false
      t.decimal :size_mb
      t.integer :position, null: false, default: 0

      t.timestamps
    end
  end
end
