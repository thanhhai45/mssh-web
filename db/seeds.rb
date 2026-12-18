# Releases come from db/seeds/releases.json, exported from GitHub:
#   gh release view v2.0.0 -R thanhhai45/mssh --json tagName,publishedAt,name,body,assets
# Safe to run again: releases are matched on version.

ASSET_KINDS = [
  [ /macos-universal\.dmg\z/,  "macos",   "universal", "Disk image",            "Apple silicon and Intel" ],
  [ /macos-universal\.zip\z/,  "macos",   "universal", "Zip archive",           "Apple silicon and Intel" ],
  [ /installer\.exe\z/,        "windows", "x64",       "Installer",             "Windows 10 (1809+) and 11" ],
  [ /windows-amd64\.zip\z/,    "windows", "x64",       "Portable zip",          "Nothing to install, needs WebView2" ],
  [ /_amd64\.deb\z/,           "linux",   "x86_64",    "Ubuntu, Debian, Mint",  ".deb package" ],
  [ /_arm64\.deb\z/,           "linux",   "arm64",     "Ubuntu, Debian, Mint",  ".deb package" ],
  [ /x86_64\.rpm\z/,           "linux",   "x86_64",    "Fedora, openSUSE",      ".rpm package" ],
  [ /aarch64\.rpm\z/,          "linux",   "arm64",     "Fedora, openSUSE",      ".rpm package" ],
  [ /\.AppImage\z/,            "linux",   "x86_64",    "Any other distribution", "AppImage, nothing to install" ]
].freeze

JSON.parse(File.read(Rails.root.join("db/seeds/releases.json"))).each do |data|
  version = data["tag"].delete_prefix("v")
  release = Release.find_or_initialize_by(version: version)
  body = data["body"].to_s
  release.update!(
    released_on: Date.parse(data["published"]),
    title: data["name"].presence || data["tag"],
    summary: body.lines.map(&:strip).find { |line| line.present? && !line.start_with?("#", "|", "-", ">", "`") }&.truncate(220),
    notes: body,
    published: true
  )
  data["assets"].each do |asset|
    kind = ASSET_KINDS.index { |pattern, *| asset["name"].match?(pattern) }
    next unless kind
    _, os, arch, label, note = ASSET_KINDS[kind]
    release.assets.find_or_initialize_by(file_name: asset["name"]).update!(
      os: os, arch: arch, label: label, note: note, position: kind,
      size_mb: (asset["size"].to_f / 1.megabyte).round(1)
    )
  end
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
