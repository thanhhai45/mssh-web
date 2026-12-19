require "test_helper"

class ReleaseTest < ActiveSupport::TestCase
  test "each OS gets the newest release that ships a file for it, by version" do
    create_releases
    current = Release.current_by_os.transform_values(&:version)
    assert_equal({ "macos" => "2.0.0", "windows" => "1.0.0", "linux" => "1.0.0" }, current)
  end

  test "download URL points at the GitHub release file" do
    v2, = create_releases
    assert_equal "https://github.com/thanhhai45/mssh/releases/download/v2.0.0/mssh-v2.0.0-macos-universal.dmg", v2.assets.first.url
  end

  test "version must look like a version" do
    assert_not Release.new(version: "latest").valid?
  end
end
