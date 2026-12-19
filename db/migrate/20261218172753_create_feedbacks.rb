class CreateFeedbacks < ActiveRecord::Migration[8.1]
  def change
    create_table :feedbacks do |t|
      t.string :name
      t.string :email
      t.integer :rating, null: false
      t.string :category
      t.text :message, null: false
      t.string :os
      t.string :app_version
      t.string :status, null: false, default: "new"

      t.timestamps
    end
  end
end
