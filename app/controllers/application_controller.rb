class ApplicationController < ActionController::Base
  include TracksVisits

  # Link previews and some crawlers claim to be an old Safari: do not turn them away.
  allow_browser versions: :modern, unless: :bot?
  stale_when_importmap_changes
end
