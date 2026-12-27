require "test_helper"

class PublicPagesTest < ActionDispatch::IntegrationTest
  setup { create_releases }

  test "every public page renders and counts a view" do
    { "/" => "home", "/releases" => "releases", "/features" => "features", "/security" => "security", "/donate" => "donate", "/feedback" => "feedback" }.each do |path, page|
      assert_difference -> { PageView.where(page: page).count }, 1, path do
        get path, headers: browser_headers
        assert_response :success, path
      end
    end
  end

  test "the home page shows the Christmas tree only in the holiday season" do
    { Date.new(2026, 12, 1) => 1, Date.new(2026, 12, 27) => 1, Date.new(2026, 12, 28) => 0, Date.new(2026, 11, 30) => 0 }.each do |date, count|
      travel_to(date.noon) do
        get "/", headers: browser_headers
        assert_select "[data-controller=christmas-tree] canvas", count: count
      end
    end
  end

  test "bots are not counted" do
    assert_no_difference -> { PageView.count } do
      get "/releases", headers: { "User-Agent" => "Googlebot/2.1" }
    end
  end

  test "releases page shows the current version per OS" do
    get "/releases", headers: browser_headers
    assert_select "[data-os-card=macos] .badge", text: "v2.0.0"
    assert_select "[data-os-card=windows] .badge", text: "v1.0.0"
  end

  test "a download is counted, then redirected to GitHub" do
    asset = ReleaseAsset.find_by!(os: "linux")
    assert_difference -> { DownloadClick.count }, 1 do
      get "/download/#{asset.id}?from=releases", headers: browser_headers
    end
    assert_redirected_to asset.url
    click = DownloadClick.last
    assert_equal [ "linux", "1.0.0", "macos", "releases" ], [ click.os, click.version, click.visitor_os, click.source ]
  end

  test "section reports add up per section and keep the deepest position" do
    get "/features", headers: browser_headers
    token = css_select('meta[name="page-view-token"]').first["content"]
    post "/t", params: { token: token, depth: 3, last: "terminal", sections: [ { id: "workspaces", position: 1, ms: 4000 }, { id: "terminal", position: 3, ms: 1500 } ] }.to_json,
               headers: browser_headers.merge("CONTENT_TYPE" => "application/json")
    post "/t", params: { token: token, depth: 2, last: "connections", sections: [ { id: "workspaces", position: 1, ms: 1000 }, { id: "nope", ms: 9 } ] }.to_json,
               headers: browser_headers.merge("CONTENT_TYPE" => "application/json")
    view = PageView.find_by!(token: token)
    assert_equal 3, view.max_depth
    assert_equal "connections", view.last_section
    assert_equal 5000, view.section_views.find_by!(section: "workspaces").dwell_ms
    assert_nil view.section_views.find_by(section: "nope")
    assert_equal 6500, view.engaged_ms
  end

  test "www redirects to the bare domain, keeping path and query" do
    host! "www.example.com"
    get "/releases?from=x", headers: browser_headers
    assert_response :moved_permanently
    assert_redirected_to "http://example.com/releases?from=x"
  end
end
