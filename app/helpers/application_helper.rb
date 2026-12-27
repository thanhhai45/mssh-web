module ApplicationHelper
  # Redcarpet does not see a fenced code block inside a list item: it hands
  # it over as a code span holding the language line and the code. Release
  # notes do that (one backup command per system), so draw those as blocks.
  class NotesRenderer < Redcarpet::Render::HTML
    # Notes sit under the page's h2 and the version's h3, so their own "##" starts at h4.
    def header(text, level)
      level = (level + 2).clamp(4, 6)
      "<h#{level}>#{text}</h#{level}>"
    end

    def codespan(code)
      language, body = code.split("\n", 2)
      return "<code>#{ERB::Util.h(code)}</code>" unless body.present? && language.match?(/\A[\w+-]*\z/)

      "<pre><code>#{ERB::Util.h(body.strip)}</code></pre>"
    end
  end

  ICON_DIR = Rails.root.join("app/assets/icons")
  OS_ICONS = { "macos" => "brand-apple", "windows" => "brand-windows", "linux" => "brand-linux" }.freeze

  # Inline SVG from app/assets/icons: Lucide (stroke) or brand-* (fill).
  def icon(name, css = "size-5", label: nil)
    svg = icon_source(name)
    brand = name.start_with?("brand-")
    attrs = %(class="#{css} shrink-0" #{label ? %(role="img" aria-label="#{ERB::Util.h(label)}") : 'aria-hidden="true"'} focusable="false")
    attrs += ' fill="currentColor"' if brand
    svg.sub(/<svg\b[^>]*?(viewBox="[^"]+")[^>]*>/) do
      viewbox = Regexp.last_match(1)
      stroke = brand ? "" : ' fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"'
      %(<svg xmlns="http://www.w3.org/2000/svg" #{viewbox}#{stroke} #{attrs}>)
    end.sub(/<title>.*?<\/title>/m, "").html_safe
  end

  def os_icon(os, css = "size-5") = icon(OS_ICONS.fetch(os, "server"), css, label: ReleaseAsset::OS_NAMES[os])

  def markdown(text)
    renderer = NotesRenderer.new(escape_html: true, safe_links_only: true, link_attributes: { rel: "noopener", target: "_blank" })
    Redcarpet::Markdown.new(renderer, tables: true, fenced_code_blocks: true, autolink: true, no_intra_emphasis: true, strikethrough: true)
                      .render(text.to_s).html_safe
  end

  # The home page hero shows a Christmas tree from 1 to 27 December.
  def christmas_season?(date = Date.current)
    date.month == 12 && date.day <= 27
  end

  def nav_active?(path) = path == root_path ? current_page?(root_path) : request.path.start_with?(path)

  # A title that already says "mssh" is used as it is.
  def page_title(title = nil)
    content_for(:title, title) if title
    title = content_for(:title).presence || Site::TITLE
    title.match?(/\bmssh\b/) ? title : "#{title} · mssh"
  end

  def page_description = content_for(:description).presence || Site::DESCRIPTION

  # One address per page: /features/ and /features?x=1 both point at /features.
  def canonical_url = request.base_url + (request.path.chomp("/").presence || "/")

  def feature_shot(feature_id, file)
    image_path("features/#{feature_id}/#{file}.webp")
  end

  # The 16:10 screenshots also come 800px wide (<file>-800.webp), for phones and thumbnails.
  # nil for the few that are smaller or cropped: those are used as they are.
  def small_feature_shot(feature_id, file)
    feature_shot(feature_id, "#{file}-800") if Rails.root.join("app/assets/images/features/#{feature_id}/#{file}-800.webp").exist?
  end

  def feature_shot_srcset(feature_id, file)
    small = small_feature_shot(feature_id, file)
    "#{small} 800w, #{feature_shot(feature_id, file)} 2160w" if small
  end

  def feature_shot_tag(feature_id, file, sizes: "(min-width: 1088px) 1024px, 100vw", **options)
    srcset = feature_shot_srcset(feature_id, file)
    options = { srcset: srcset, sizes: sizes, width: 2160, height: 1350 }.merge(options) if srcset
    image_tag feature_shot(feature_id, file), **options
  end

  def kbd(*keys) = safe_join(keys.map { tag.kbd(_1, class: "kbd kbd-sm") }, " ")

  private

  ICON_CACHE = Concurrent::Map.new

  def icon_source(name)
    ICON_CACHE.compute_if_absent(name) do
      path = ICON_DIR.join("#{name}.svg")
      File.read(path.exist? ? path : ICON_DIR.join("info.svg"))
    end
  end
end
