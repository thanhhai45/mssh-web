class ReleasesController < ApplicationController
  def index
    track_page_view("releases")
    @releases = Release.published.by_version
    @current = Release.current_by_os
  end
end
