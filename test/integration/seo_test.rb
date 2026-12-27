require "test_helper"

class SeoTest < ActionDispatch::IntegrationTest
  PAGES = %w[/ /releases /features /security /donate /feedback].freeze

  setup { create_releases }

  test "each page has its own title and description, short enough for a search result" do
    heads = PAGES.map do |path|
      get path, headers: browser_headers
      title = css_select("title").text
      description = css_select("meta[name=description]").first["content"]
      assert_operator title.length, :<=, 60, "#{path}: #{title}"
      assert_operator description.length, :<=, 160, "#{path}: #{description}"
      assert_includes title, "mssh", path
      assert_select "h1", count: 1
      [ title, description ]
    end
    assert_equal PAGES.size, heads.map(&:first).uniq.size
    assert_equal PAGES.size, heads.map(&:last).uniq.size
  end

  test "the canonical address has no trailing slash and no query" do
    { "/" => "http://example.com/", "/features/" => "http://example.com/features", "/releases?from=x" => "http://example.com/releases" }.each do |path, url|
      get path, headers: browser_headers
      assert_select "link[rel=canonical][href=?]", url, count: 1
      assert_select "meta[property='og:url'][content=?]", url
    end
  end

  test "the thank-you page stays out of search results" do
    get "/feedback/thanks", headers: browser_headers
    assert_select "meta[name=robots][content=noindex]"
    assert_select "link[rel=canonical]", count: 0
    get "/", headers: browser_headers
    assert_select "meta[name=robots]", count: 0
  end

  test "the home page describes the site, the app and the FAQ" do
    get "/", headers: browser_headers
    graph = JSON.parse(css_select("script[type='application/ld+json']").first.text)["@graph"].index_by { _1["@type"] }
    assert_equal "2.0.0", graph["SoftwareApplication"]["softwareVersion"]
    assert_equal "0", graph["SoftwareApplication"]["offers"]["price"]
    assert_equal "http://example.com/", graph["WebSite"]["url"]
    assert_equal Site::FAQS.size, graph["FAQPage"]["mainEntity"].size
  end

  test "robots.txt names the sitemap, and the sitemap dates the pages a release changes" do
    get "/robots.txt"
    assert_response :success
    assert_equal "text/plain", response.media_type
    assert_includes response.body, "Sitemap: http://example.com/sitemap.xml"
    assert_includes response.body, "Disallow: /download/"

    get "/sitemap.xml"
    urls = Nokogiri::XML(response.body).remove_namespaces!.xpath("//url").to_h { [ URI(_1.at("loc").text).path, _1.at("lastmod")&.text ] }
    assert_equal PAGES.sort, urls.keys.sort
    assert_equal Release.maximum(:updated_at).iso8601, urls["/releases"]
    assert_nil urls["/security"]
  end

  test "link previews that claim to be an old Safari get the page, a real old browser does not" do
    old_safari = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_11_1) AppleWebKit/601.2.4 (KHTML, like Gecko) Version/9.0.1 Safari/601.2.4"
    get "/", headers: { "User-Agent" => "#{old_safari} facebookexternalhit/1.1 Facebot Twitterbot/1.0" }
    assert_response :success
    get "/", headers: { "User-Agent" => old_safari }
    assert_response :not_acceptable
  end

  test "headings in release notes sit below the version's own heading" do
    get "/releases", headers: browser_headers
    assert_select "h3", text: "v2.0.0"
    assert_select ".prose-notes h4", text: "New"
    assert_select ".prose-notes h2", count: 0
  end

  test "every srcset names a screenshot that exists" do
    %w[/ /features /security].each do |path|
      get path, headers: browser_headers
      sets = css_select("img[srcset]").map { _1["srcset"] }
      assert sets.any?, path
      sets.flat_map { |set| set.split(", ").map { _1.split.first } }.uniq.each do |src|
        get src
        assert_response :success, src
      end
    end
  end
end
