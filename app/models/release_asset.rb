class ReleaseAsset < ApplicationRecord
  OSES = %w[macos windows linux].freeze
  OS_NAMES = { "macos" => "macOS", "windows" => "Windows", "linux" => "Linux" }.freeze

  belongs_to :release
  has_many :download_clicks, dependent: :nullify

  validates :os, inclusion: { in: OSES }
  validates :file_name, presence: true

  def url = "#{Site::REPO}/releases/download/#{release.tag}/#{file_name}"
  def os_name = OS_NAMES.fetch(os, os)
  def extension = file_name[/\.(dmg|zip|exe|deb|rpm|AppImage)\z/i, 1]&.then { ".#{_1}" }
end
