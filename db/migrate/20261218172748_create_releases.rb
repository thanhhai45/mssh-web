class CreateReleases < ActiveRecord::Migration[8.1]
  def change
    create_table :releases do |t|
      t.string :version, null: false
      t.date :released_on
      t.string :title
      t.text :summary
      t.text :notes
      t.boolean :published, null: false, default: true

      t.timestamps
    end
    add_index :releases, :version, unique: true
  end
end
