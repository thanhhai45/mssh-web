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
end
