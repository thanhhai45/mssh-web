class Feedback < ApplicationRecord
  CATEGORIES = { "praise" => "Something I like", "bug" => "Something is broken",
                 "idea" => "An idea or request", "question" => "A question", "other" => "Other" }.freeze
  STATUSES = %w[new read done].freeze
  MAX_IMAGES = 5
  MAX_IMAGE_BYTES = 5.megabytes
  IMAGE_TYPES = %w[image/png image/jpeg image/webp image/gif].freeze

  has_many_attached :screenshots

  validates :rating, inclusion: { in: 1..5, message: "pick between 1 and 5 stars" }
  validates :category, inclusion: { in: CATEGORIES.keys }
  validates :message, presence: true, length: { minimum: 10, maximum: 5000 }
  validates :name, length: { maximum: 80 }
  validates :email, length: { maximum: 120 }, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :status, inclusion: { in: STATUSES }
  validates :published, absence: { message: "needs the sender's permission" }, unless: :share_consent
  validate :screenshots_are_small_images

  # On the public pages: the sender agreed and the maintainer picked it.
  scope :shown_publicly, -> { where(share_consent: true, published: true).newest_first }
  scope :newest_first, -> { order(created_at: :desc) }

  def category_label = CATEGORIES.fetch(category, category)

  private

  def screenshots_are_small_images
    errors.add(:screenshots, "at most #{MAX_IMAGES} images") if screenshots.size > MAX_IMAGES
    screenshots.each do |file|
      errors.add(:screenshots, "#{file.filename} is not a PNG, JPEG, WebP or GIF") unless IMAGE_TYPES.include?(file.content_type)
      errors.add(:screenshots, "#{file.filename} is larger than 5 MB") if file.byte_size > MAX_IMAGE_BYTES
    end
  end
end
