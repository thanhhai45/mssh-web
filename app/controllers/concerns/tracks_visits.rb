# Counts visits to the public pages without storing an IP address: a random
# visitor id in a signed cookie, the visitor's OS family and the referring host.
module TracksVisits
  extend ActiveSupport::Concern

  BOT = /bot|crawl|spider|slurp|preview|facebookexternalhit|curl|wget|python|headless|lighthouse|monitor|inspectiontool/i

  included do
    helper_method :page_view
  end

  private

  attr_reader :page_view

  def track_page_view(page)
    return if bot? || request.head?
    @page_view = PageView.create!(
      page: page, visitor_id: visitor_id, session_id: visit_session_id,
      referrer_host: referrer_host, device: device, visitor_os: visitor_os
    )
  rescue ActiveRecord::ActiveRecordError => e
    Rails.logger.warn("page view not recorded: #{e.message}")
    nil
  end

  def bot? = request.user_agent.blank? || request.user_agent.match?(BOT)

  def visitor_id
    cookies.permanent.signed[:vid] ||= { value: SecureRandom.uuid, httponly: true, same_site: :lax }
    cookies.signed[:vid]
  end

  # A visit ends after 30 minutes without a page.
  def visit_session_id
    id = cookies.signed[:sid].presence || SecureRandom.uuid
    cookies.signed[:sid] = { value: id, expires: 30.minutes, httponly: true, same_site: :lax }
    id
  end

  def referrer_host
    host = URI.parse(request.referer.to_s).host
    host unless host.nil? || host == request.host
  rescue URI::InvalidURIError
    nil
  end

  def device = request.user_agent.to_s.match?(/Mobi|Android|iPhone|iPad/) ? "mobile" : "desktop"

  def visitor_os
    case request.user_agent.to_s
    when /iPhone|iPad/ then "ios"
    when /Android/ then "android"
    when /Mac OS X|Macintosh/ then "macos"
    when /Windows/ then "windows"
    when /Linux|X11|CrOS/ then "linux"
    else "other"
    end
  end
end
