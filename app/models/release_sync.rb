require "net/http"

# Copies mssh's GitHub releases into the database, so a new version shows up on
# the site without a code change. Runs daily: see config/crontab.
module ReleaseSync
  API_URL = "#{Site::REPO.sub("https://github.com/", "https://api.github.com/repos/")}/releases?per_page=100"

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

  # Adds releases at least as recent as the newest one here and refreshes the
  # ones already here. Older releases the site never had stay on GitHub only.
  # Returns the versions added.
  def self.run(releases = fetch)
    newest = Release.maximum(:released_on)
    known = Release.pluck(:version)

    releases.filter_map do |data|
      version = data["tag_name"].to_s.delete_prefix("v")
      next if data["draft"] || data["prerelease"] || !version.match?(Release::VERSION)

      added = known.exclude?(version)
      next if added && newest && Date.parse(data["published_at"]) < newest
      # The release workflow may still be uploading: the next run picks it up.
      next if added && data["assets"].none? { |asset| kind_index(asset["name"]) }

      import(version: version, published: data["published_at"], title: data["name"], body: data["body"], assets: data["assets"])
      version if added
    end
  end

  # Matched on version and file name, so running it again is safe. Leaves
  # `published` alone: a release hidden in the admin stays hidden.
  def self.import(version:, published:, title:, body:, assets:)
    Release.transaction do
      release = Release.find_or_initialize_by(version: version)
      notes = ReleaseNotes.clean(body)
      release.update!(
        released_on: Date.parse(published),
        title: title.presence || "v#{version}",
        summary: notes.lines.map(&:strip).find { |line| line.present? && !line.start_with?("#", "|", "-", ">", "`") }&.truncate(220),
        notes: notes
      )
      assets.each do |asset|
        kind = kind_index(asset["name"]) or next
        _, os, arch, label, note = ASSET_KINDS[kind]
        release.assets.find_or_initialize_by(file_name: asset["name"]).update!(
          os: os, arch: arch, label: label, note: note, position: kind,
          size_mb: (asset["size"].to_f / 1.megabyte).round(1)
        )
      end
      release
    end
  end

  def self.fetch
    uri = URI(API_URL)
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 10, read_timeout: 20) do |http|
      http.get(uri.request_uri, "Accept" => "application/vnd.github+json")
    end
    raise "GitHub answered #{response.code} for #{API_URL}" unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body)
  end

  def self.kind_index(file_name) = ASSET_KINDS.index { |pattern, *| file_name.match?(pattern) }
end
