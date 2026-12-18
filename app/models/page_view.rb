# One visit to a tracked page. The browser reports back which sections it saw
# and for how long, keyed by `token`, which the page carries in a meta tag.
class PageView < ApplicationRecord
  TRACKED = %w[home releases features security donate feedback].freeze

  has_many :section_views, dependent: :delete_all

  validates :page, inclusion: { in: TRACKED }

  before_validation { self.token ||= SecureRandom.uuid }

  scope :between, ->(range) { where(created_at: range) }
end
