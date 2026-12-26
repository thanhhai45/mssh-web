# A starting set of releases, so a new database works offline. Newer ones come from
# GitHub with `bin/rails releases:sync`; this file does not need updating.

JSON.parse(File.read(Rails.root.join("db/seeds/releases.json"))).each do |data|
  ReleaseSync.import(version: data["tag"].delete_prefix("v"), published: data["published"], title: data["name"], body: data["body"], assets: data["assets"])
end

puts "Releases: #{Release.count}, files: #{ReleaseAsset.count}"
puts "Current: " + Release.current_by_os.map { |os, r| "#{os} #{r&.version}" }.join(", ")

# Demo analytics so the dashboard has something to draw in development.
if Rails.env.development? && ENV["DEMO_ANALYTICS"] != "0" && PageView.none?
  rng = Random.new(7)
  sections = Site::FEATURES.map { _1[:id] }
  assets = ReleaseAsset.includes(:release).to_a
  60.downto(0) do |days_ago|
    day = days_ago.days.ago.beginning_of_day
    (15 + rng.rand(25) + (60 - days_ago) / 3).times do
      at = [ day + rng.rand(86_400), 2.minutes.ago ].min
      visitor = "demo-#{rng.rand(900)}"
      os = %w[macos macos macos windows linux linux].sample(random: rng)
      PageView.create!(page: "releases", visitor_id: visitor, visitor_os: os, device: "desktop", created_at: at, referrer_host: %w[github.com google.com news.ycombinator.com reddit.com].sample(random: rng))
      next if rng.rand > 0.45
      candidates = assets.select { _1.os == os && _1.release.version == Release.current_by_os[os]&.version }
      candidates = assets.select { _1.os == os } if candidates.empty? || rng.rand < 0.08
      asset = candidates.sample(random: rng) or next
      DownloadClick.create!(release_asset: asset, version: asset.release.version, os: asset.os, arch: asset.arch,
                            file_name: asset.file_name, visitor_id: visitor, visitor_os: os, source: "releases", created_at: at + 40)
    end
    (8 + rng.rand(18)).times do
      at = [ day + rng.rand(86_400), 2.minutes.ago ].min
      depth = [ (rng.rand**0.7 * sections.size).ceil, 1 ].max
      view = PageView.create!(page: "features", visitor_id: "demo-#{rng.rand(900)}", device: "desktop", created_at: at,
                              max_depth: depth, last_section: sections[depth - 1])
      engaged = 0
      sections.first(depth).each_with_index do |section, i|
        dwell = (rng.rand(4_000..22_000) * (section.in?(%w[logs docker server]) ? 1.6 : 1)).to_i
        engaged += dwell
        view.section_views.create!(section: section, position: i, dwell_ms: dwell, created_at: at)
      end
      view.update_columns(engaged_ms: engaged)
    end
    %w[home security donate feedback].each do |page|
      rng.rand(4..20).times { PageView.create!(page: page, visitor_id: "demo-#{rng.rand(900)}", created_at: [ day + rng.rand(86_400), 2.minutes.ago ].min) }
    end
  end
  puts "Demo analytics: #{PageView.count} page views, #{DownloadClick.count} downloads"
end
