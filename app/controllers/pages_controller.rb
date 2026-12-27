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
    # These two change with every release; the others have no date we can vouch for.
    released = Release.published.maximum(:updated_at)
    @pages = { root_url => released, releases_url => released, features_url => nil, security_url => nil, donate_url => nil, new_feedback_url => nil }
  end

  def robots
    expires_in 1.day, public: true
  end
end
