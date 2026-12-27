class PagesController < ApplicationController
  def home
    track_page_view("home")
    @current = Release.current_by_os
    @feedbacks = Feedback.shown_publicly.limit(6)
  end

  def features
    track_page_view("features")
  end

  def security
    track_page_view("security")
  end

  def donate
    track_page_view("donate")
  end

  def sitemap
    @pages = [ root_url, releases_url, features_url, security_url, donate_url, new_feedback_url ]
  end
end
