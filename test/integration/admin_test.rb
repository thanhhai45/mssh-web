require "test_helper"

class AdminTest < ActionDispatch::IntegrationTest
  setup { create_releases }

  def auth = { "HTTP_AUTHORIZATION" => ActionController::HttpAuthentication::Basic.encode_credentials("admin", "mssh-admin") }

  test "admin needs a password" do
    get "/admin", headers: browser_headers
    assert_response :unauthorized
  end

  test "admin pages render" do
    %w[/admin /admin?days=7 /admin/features /admin/feedbacks /admin/releases /admin/releases/new].each do |path|
      get path, headers: browser_headers.merge(auth)
      assert_response :success, path
    end
  end

  test "feedback goes on the site and off again, only with the sender's consent" do
    agreed = Feedback.create!(rating: 5, category: "praise", message: "You may show this.", share_consent: true)
    private_one = Feedback.create!(rating: 5, category: "praise", message: "Between us only.")
    headers = browser_headers.merge(auth)

    get "/admin/feedbacks/#{agreed.id}", headers: headers
    assert_select "button", text: "Show on the site"
    patch "/admin/feedbacks/#{agreed.id}", params: { feedback: { published: true } }, headers: headers
    assert agreed.reload.published
    patch "/admin/feedbacks/#{agreed.id}", params: { feedback: { published: false } }, headers: headers
    assert_not agreed.reload.published

    get "/admin/feedbacks/#{private_one.id}", headers: headers
    assert_select "button", text: "Show on the site", count: 0
    patch "/admin/feedbacks/#{private_one.id}", params: { feedback: { published: true } }, headers: headers
    assert_not private_one.reload.published
  end
end
