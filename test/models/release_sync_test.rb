require "test_helper"

class ReleaseSyncTest < ActiveSupport::TestCase
  setup { create_releases }

  def github_release(version, published: "2026-12-26T09:37:05Z", files: [ "mssh-v#{version}-macos-universal.dmg", "SHA256SUMS" ], **extra)
    { "tag_name" => "v#{version}", "name" => "v#{version}", "published_at" => published, "draft" => false, "prerelease" => false,
      "body" => "Notes.\n\n## Checking the download\n\nsha256sum", "assets" => files.map { { "name" => _1, "size" => 15_305_802 } } }.merge(extra.stringify_keys)
  end

  test "adds a new release with its installers and makes it current" do
    assert_equal [ "2.0.2" ], ReleaseSync.run([ github_release("2.0.2") ])
    release = Release.current_by_os["macos"]
    assert_equal [ "2.0.2", "Notes.", Date.new(2026, 12, 26) ], [ release.version, release.notes, release.released_on ]
    assert_equal [ [ "mssh-v2.0.2-macos-universal.dmg", "macos", 14.6 ] ], release.assets.map { [ _1.file_name, _1.os, _1.size_mb.to_f ] }
    assert_equal "2.0.2", Release.latest_version
  end

  test "running twice changes nothing and keeps download links" do
    ReleaseSync.run([ github_release("2.0.2") ])
    ids = ReleaseAsset.ids.sort
    assert_equal [], ReleaseSync.run([ github_release("2.0.2") ])
    assert_equal ids, ReleaseAsset.ids.sort
  end

  test "refreshes a known release but keeps it hidden" do
    release = Release.find_by!(version: "1.0.0")
    release.update!(published: false)
    ReleaseSync.run([ github_release("1.0.0", published: "2026-10-24T18:25:25Z", body: "Corrected.") ])
    assert_equal [ "Corrected.", false ], [ release.reload.notes, release.published ]
  end

  test "skips drafts, pre-releases, odd tags, old releases and ones still uploading" do
    skipped = [
      github_release("3.0.0", draft: true), github_release("3.0.1", prerelease: true), github_release("3.0.2-rc1"),
      github_release("0.8.1", published: "2026-10-11T10:10:59Z"), github_release("3.0.3", files: [ "SHA256SUMS" ])
    ]
    assert_no_difference -> { Release.count } do
      assert_equal [], ReleaseSync.run(skipped)
    end
  end
end
