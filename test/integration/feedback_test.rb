require "test_helper"

class FeedbackTest < ActionDispatch::IntegrationTest
  test "feedback with a screenshot is saved" do
    image = fixture_file_upload(Rails.root.join("public/icon.png"), "image/png")
    assert_difference -> { Feedback.count }, 1 do
      post "/feedback", params: { feedback: { rating: 4, category: "bug", message: "The files drawer froze on a 2 GB upload.", screenshots: [ image ] } }, headers: browser_headers
    end
    assert_redirected_to "/feedback/thanks"
    assert_equal 1, Feedback.last.screenshots.count
  end

  test "invalid feedback shows the errors" do
    post "/feedback", params: { feedback: { rating: 0, category: "bug", message: "short" } }, headers: browser_headers
    assert_response :unprocessable_entity
    assert_select ".alert-error"
  end

  test "a text file is refused as a screenshot" do
    file = fixture_file_upload(Rails.root.join("README.md"), "text/plain")
    assert_no_difference -> { Feedback.count } do
      post "/feedback", params: { feedback: { rating: 5, category: "idea", message: "Please add Touch ID unlock.", screenshots: [ file ] } }, headers: browser_headers
    end
  end

  test "the sender's consent is saved, and is off unless ticked" do
    base = { rating: 5, category: "praise", message: "Love the Docker tab." }
    post "/feedback", params: { feedback: base.merge(share_consent: "1", published: "1") }, headers: browser_headers
    assert_equal [ true, false ], Feedback.last.values_at(:share_consent, :published)
    post "/feedback", params: { feedback: base }, headers: browser_headers
    assert_not Feedback.last.share_consent
  end

  test "home and feedback pages show only published feedback, without the email" do
    base = { rating: 5, category: "praise", email: "secret@example.org", share_consent: true }
    Feedback.create!(**base, message: "Shown <b>message</b>", name: "Linh", os: "macos", app_version: "2.0.2", published: true)
    Feedback.create!(**base, message: "Waiting for review")
    %w[/ /feedback].each do |path|
      get path, headers: browser_headers
      assert_select "figure", 1, path
      assert_select "figure blockquote", text: "Shown <b>message</b>"
      assert_select "figcaption", text: /Linh\s+macOS · v2\.0\.2/
      assert_no_match(/secret@example\.org|Waiting for review/, response.body)
    end
  end

  test "no published feedback, no section" do
    get "/", headers: browser_headers
    assert_response :success
    assert_select "#feedback", 0
  end
end
