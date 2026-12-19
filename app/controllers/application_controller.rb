class ApplicationController < ActionController::Base
  include TracksVisits

  allow_browser versions: :modern
  stale_when_importmap_changes
end
