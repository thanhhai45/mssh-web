class AddPublishingToFeedbacks < ActiveRecord::Migration[8.1]
  def change
    # Feedback sent before this was promised to stay private, so it defaults to no consent.
    add_column :feedbacks, :share_consent, :boolean, default: false, null: false
    add_column :feedbacks, :published, :boolean, default: false, null: false
  end
end
