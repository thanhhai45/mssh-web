# The numbers behind /admin, for the last `days` days (today included), with
# the period before it for comparison.
class Analytics
  attr_reader :days, :range, :previous

  def initialize(days: 30)
    @days = days
    to = Time.current.end_of_day
    from = (days - 1).days.ago.beginning_of_day
    @range = from..to
    @previous = (from - days.days)..(from - 1.second)
  end

  def dates = (range.begin.to_date..range.end.to_date).to_a

  def pages
    PageView.between(range).group(:page).count.sort_by { -_2 }
  end

  # ---------- Releases page ----------

  def releases
    views = PageView.between(range).where(page: "releases")
    clicks = DownloadClick.between(range)
    previous_views = PageView.between(previous).where(page: "releases")
    previous_clicks = DownloadClick.between(previous)
    visitors = views.distinct.count(:visitor_id)
    downloaders = clicks.distinct.count(:visitor_id)

    {
      kpis: [
        kpi("Page views", views.count, previous_views.count),
        kpi("Unique visitors", visitors, previous_views.distinct.count(:visitor_id)),
        kpi("Downloads", clicks.count, previous_clicks.count),
        kpi("Visitors who downloaded", visitors.zero? ? 0 : (downloaders * 100.0 / visitors).round(1),
            nil, suffix: "%")
      ],
      daily_views: daily(views),
      daily_downloads: daily(clicks),
      daily_downloads_by_os: ReleaseAsset::OSES.index_with { |os| daily(clicks.where(os: os)) },
      by_os: ReleaseAsset::OSES.index_with { |os| clicks.where(os: os).count },
      by_version: clicks.group(:version, :os).count
                        .group_by { |(version, _), _| version }
                        .map { |version, rows| [ version, rows.to_h { |(_, os), n| [ os, n ] } ] }
                        .sort_by { |version, _| Gem::Version.new(version) }.reverse,
      by_file: clicks.group(:file_name, :os, :version).order(count_all: :desc).limit(15).count,
      visitor_os: views.group(:visitor_os).count.sort_by { -_2 },
      referrers: views.where.not(referrer_host: nil).group(:referrer_host).order(count_all: :desc).limit(8).count
    }
  end

  # ---------- Features page ----------

  def features
    views = PageView.between(range).where(page: "features")
    total = views.count
    sections = SectionView.joins(:page_view).merge(views)
    reached = sections.group(:section).distinct.count(:page_view_id)
    dwell = sections.group(:section).sum(:dwell_ms)
    exits = views.where.not(last_section: nil).group(:last_section).count
    engaged = views.where("engaged_ms > 0")

    rows = Site::FEATURES.each_with_index.map do |feature, i|
      id = feature[:id]
      seen = reached[id].to_i
      {
        id: id, title: feature[:title], position: i + 1,
        reached: seen, reach_pct: pct(seen, total),
        avg_dwell_s: seen.zero? ? 0 : (dwell[id].to_i / seen / 1000.0).round(1),
        total_dwell_min: (dwell[id].to_i / 60_000.0).round(1),
        exits: exits[id].to_i, exit_pct: pct(exits[id].to_i, exits.values.sum)
      }
    end

    {
      kpis: [
        kpi("Page views", total, PageView.between(previous).where(page: "features").count),
        kpi("Unique visitors", views.distinct.count(:visitor_id), PageView.between(previous).where(page: "features").distinct.count(:visitor_id)),
        kpi("Avg. time reading", ((engaged.average(:engaged_ms) || 0) / 1000.0).round, nil, suffix: " s"),
        kpi("Avg. sections reached", (views.where("max_depth > 0").average(:max_depth) || 0).to_f.round(1), nil, suffix: " / #{Site::FEATURES.size}")
      ],
      daily_views: daily(views),
      sections: rows,
      most_read: rows.max_by { _1[:avg_dwell_s] },
      most_exits: rows.max_by { _1[:exits] }
    }
  end

  private

  def daily(scope)
    counts = scope.group(Arel.sql("DATE(#{scope.table_name}.created_at AT TIME ZONE 'UTC' AT TIME ZONE '#{Time.zone.tzinfo.name}')")).count
    dates.map { |date| counts[date].to_i }
  end

  def kpi(label, value, before, suffix: "")
    change = before.nil? || before.zero? ? nil : ((value - before) * 100.0 / before).round
    { label: label, value: value, change: change, suffix: suffix }
  end

  def pct(part, whole) = whole.zero? ? 0 : (part * 100.0 / whole).round(1)
end
