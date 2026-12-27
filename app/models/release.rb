class Release < ApplicationRecord
  VERSION = /\A\d+\.\d+\.\d+\z/

  has_many :assets, -> { order(:position, :id) }, class_name: "ReleaseAsset", dependent: :destroy

  accepts_nested_attributes_for :assets, allow_destroy: true, reject_if: ->(attrs) { attrs["file_name"].blank? }

  validates :version, presence: true, uniqueness: true, format: { with: VERSION, message: "looks like 2.0.0" }

  scope :published, -> { where(published: true) }
  scope :newest_first, -> { order(released_on: :desc, id: :desc) }

  # The newest published release that ships a file for each OS: macOS can be
  # on 2.0.0 while Linux and Windows are still on 1.0.0.
  def self.current_by_os
    releases = published.by_version
    ReleaseAsset::OSES.index_with { |os| releases.find { |release| release.oses.include?(os) } }
  end

  def self.latest_version = published.pluck(:version).max_by { |version| Gem::Version.new(version) }

  # Newest first by version number, not date: two releases can share a day.
  def self.by_version
    includes(:assets).to_a.sort_by { |release| Gem::Version.new(release.version) }.reverse
  end

  def tag = "v#{version}"
  def github_url = "#{Site::REPO}/releases/tag/#{tag}"
  def oses = assets.map(&:os).uniq
  def assets_for(os) = assets.select { |asset| asset.os == os }
  def major? = version.end_with?(".0.0")
end
