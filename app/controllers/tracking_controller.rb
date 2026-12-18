# Receives navigator.sendBeacon reports from section_tracker_controller.js:
#   {"token": "<page view token>", "depth": 4, "last": "logs",
#    "sections": [{"id": "logs", "position": 4, "ms": 5200}, …]}
# `ms` is the time seen since the previous report, so reports add up.
class TrackingController < ApplicationController
  skip_forgery_protection # sendBeacon cannot send the CSRF header; the token below ties a report to a real page view.

  MAX_MS = 30.minutes.in_milliseconds

  def create
    data = JSON.parse(request.raw_post.presence || "{}")
    view = PageView.find_by(token: data["token"].to_s)
    return head :no_content unless view && view.created_at > 1.day.ago

    known = Site::FEATURES.map { _1[:id] } + %w[hero video tour connection faq current install verify history]
    added = 0
    Array(data["sections"]).first(30).each do |row|
      section = row["id"].to_s
      ms = row["ms"].to_i.clamp(0, MAX_MS)
      next unless known.include?(section) && ms.positive?
      added += ms
      SectionView.upsert(
        { page_view_id: view.id, section: section, position: row["position"].to_i, dwell_ms: ms, created_at: Time.current, updated_at: Time.current },
        unique_by: %i[page_view_id section],
        on_duplicate: Arel.sql("dwell_ms = section_views.dwell_ms + EXCLUDED.dwell_ms, updated_at = EXCLUDED.updated_at")
      )
    end
    depth = [ view.max_depth, data["depth"].to_i.clamp(0, 50) ].max
    last = known.include?(data["last"].to_s) ? data["last"] : view.last_section
    view.update_columns(max_depth: depth, last_section: last, engaged_ms: view.engaged_ms + added)
    head :no_content
  rescue JSON::ParserError
    head :bad_request
  end
end
