ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    parallelize(workers: :number_of_processors)

    def create_releases
      v2 = Release.create!(version: "2.0.0", released_on: Date.new(2026, 12, 18), title: "v2.0.0", notes: "## New\n- Vault")
      v2.assets.create!(os: "macos", arch: "universal", label: "Disk image", file_name: "mssh-v2.0.0-macos-universal.dmg")
      v1 = Release.create!(version: "1.0.0", released_on: Date.new(2026, 10, 24), title: "v1.0.0")
      v1.assets.create!(os: "linux", arch: "x86_64", label: "Ubuntu", file_name: "mssh_1.0.0_amd64.deb")
      v1.assets.create!(os: "windows", arch: "x64", label: "Installer", file_name: "mssh-v1.0.0-windows-amd64-installer.exe")
      # Same day as 1.0.0 but older: ordering must follow the version, not the date.
      v010 = Release.create!(version: "0.10.0", released_on: Date.new(2026, 10, 24), title: "v0.10.0")
      v010.assets.create!(os: "windows", arch: "x64", label: "Installer", file_name: "mssh-v0.10.0-windows-amd64-installer.exe")
      [ v2, v1, v010 ]
    end
  end
end

class ActionDispatch::IntegrationTest
  # Rails defaults to www.example.com, which the www → bare domain redirect would catch
  setup { host! "example.com" }

  BROWSER = "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36"

  def browser_headers = { "User-Agent" => BROWSER }
end
