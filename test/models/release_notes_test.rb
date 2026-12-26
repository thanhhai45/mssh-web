require "test_helper"

class ReleaseNotesTest < ActiveSupport::TestCase
  test "drops the file table and checksum sections, keeps the rest" do
    notes = ReleaseNotes.clean(<<~MD)
      Fixes for 2.0.

      ## Fixed

      - **Docker:** a fix.

      ## Which file

      | You have | Download |
      |---|---|
      | macOS | `mssh.dmg` |

      ### ARM

      Another file.

      ## Known limitations

      - Windows is a preview.

      ## Checking the download

      ```bash
      # not a heading
      sha256sum -c SHA256SUMS --ignore-missing
      gh attestation verify <file> -R thanhhai45/mssh
      ```
    MD
    assert_equal "Fixes for 2.0.\n\n## Fixed\n\n- **Docker:** a fix.\n\n## Known limitations\n\n- Windows is a preview.", notes
  end

  test "drops a checksum command outside those sections but keeps other code" do
    notes = ReleaseNotes.clean("## New\n\n```bash\nshasum -a 256 -c SHA256SUMS\n```\n\n- Back up:\n  ```bash\n  # Which file\n  cp a b\n  ```\n\nEnd")
    assert_equal "## New\n\n- Back up:\n  ```bash\n  # Which file\n  cp a b\n  ```\n\nEnd", notes
  end

  test "links to other releases stay on the site" do
    assert_equal "[2.0.1](/releases#v2.0.1)", ReleaseNotes.clean("[2.0.1](https://github.com/thanhhai45/mssh/releases/tag/v2.0.1)")
  end

  test "headings that only mention files or downloads are kept" do
    body = "## Files\n\nBrowse.\n\n## Faster downloads\n\nYes."
    assert_equal body, ReleaseNotes.clean(body)
  end

  test "no body gives empty notes" do
    assert_equal "", ReleaseNotes.clean(nil)
  end
end
