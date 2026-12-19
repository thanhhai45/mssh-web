class CreateSectionViews < ActiveRecord::Migration[8.1]
  def change
    create_table :section_views do |t|
      t.references :page_view, null: false, foreign_key: true
      t.string :section
      t.integer :position
      t.integer :dwell_ms, null: false, default: 0

      t.timestamps
    end
    add_index :section_views, [ :page_view_id, :section ], unique: true
    add_index :section_views, :section
  end
end
