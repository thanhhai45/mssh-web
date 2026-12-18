module AdminHelper
  # Validated categorical slots (dataviz reference palette, dark mode), fixed per OS.
  OS_COLORS = { "macos" => "#338ced", "windows" => "#e76624", "linux" => "#00a888" }.freeze
  SERIES = %w[#338ced #e76624 #00a888 #d28e05 #e24d8b #0aac23 #9887ef #eb6263].freeze

  def chart(config, height: "h-64", label:)
    tag.div(class: "relative #{height}") do
      tag.canvas(role: "img", aria: { label: label }, data: { controller: "chart", chart_config_value: config.to_json })
    end
  end

  def kpi_card(kpi)
    tag.div(class: "surface p-5") do
      safe_join([
        tag.p(kpi[:label], class: "text-sm text-base-content/60"),
        tag.p(class: "mt-2 flex items-baseline gap-2") do
          safe_join([
            tag.span("#{number_with_delimiter(kpi[:value])}#{kpi[:suffix]}", class: "text-3xl font-semibold tabular-nums"),
            (if kpi[:change]
               up = kpi[:change] >= 0
               tag.span("#{up ? '▲' : '▼'} #{kpi[:change].abs}%", class: "text-sm #{up ? 'text-success' : 'text-error'}", title: "vs. the previous period")
             end)
          ].compact)
        end
      ])
    end
  end

  def short_dates(dates) = dates.map { _1.strftime("%-d %b") }

  def range_picker(path_helper)
    tag.div(class: "join", role: "group", aria: { label: "Period" }) do
      safe_join([ 7, 30, 90, 365 ].map do |d|
        link_to(d == 365 ? "1 year" : "#{d} days", public_send(path_helper, days: d), class: "btn btn-sm join-item #{'btn-primary' if d == range_days}")
      end)
    end
  end

  def bar_meter(value, max, color = "bg-primary")
    pct = max.to_f.zero? ? 0 : (value * 100.0 / max).clamp(0, 100)
    tag.div(class: "h-2 w-full rounded-full bg-base-300") { tag.div(class: "h-2 rounded-full #{color}", style: "width: #{pct.round(1)}%") }
  end
end
