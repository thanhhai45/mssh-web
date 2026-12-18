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
end
