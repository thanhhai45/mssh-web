require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "a fenced code block inside a list item is drawn as a block" do
    html = markdown("- Linux:\n  ```bash\n  cp -r ~/.config/mssh ~/backup\n  ```\n- Done")
    assert_includes html, "<pre><code>cp -r ~/.config/mssh ~/backup</code></pre>"
    assert_not_includes html, "bash"
  end

  test "inline code stays inline and escaped" do
    assert_includes markdown("Run `a <b>` now"), "<code>a &lt;b&gt;</code>"
  end
end
