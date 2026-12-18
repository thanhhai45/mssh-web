class DownloadClick < ApplicationRecord
  belongs_to :release_asset, optional: true

  scope :between, ->(range) { where(created_at: range) }
end
