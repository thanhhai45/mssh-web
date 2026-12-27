import { Controller } from "@hotwired/stimulus"

// <canvas data-controller="chart" data-chart-config-value='{type, labels, datasets, stacked, horizontal}'>
export default class extends Controller {
  static values = { config: Object }

  async connect() {
    await import("chart.umd")
    if (!this.element.isConnected || this.chart) return
    const css = getComputedStyle(document.documentElement)
    const text = css.getPropertyValue("--color-base-content").trim() || "#dce4ee"
    const grid = "rgba(140,160,190,0.14)"
    const { type = "line", labels, datasets, stacked = false, horizontal = false, legend = datasets.length > 1, suffix = "" } = this.configValue
    this.chart = new window.Chart(this.element, {
      type,
      data: {
        labels,
        datasets: datasets.map((d) => ({
          borderWidth: 2, pointRadius: 0, pointHoverRadius: 4, tension: 0.3, borderRadius: 4, borderSkipped: false,
          maxBarThickness: 28, ...d,
          backgroundColor: d.backgroundColor || (type === "line" ? d.color + "26" : d.color),
          borderColor: type === "bar" ? (stacked ? css.getPropertyValue("--color-base-100").trim() : d.color) : d.color,
          fill: d.fill ?? false,
        })),
      },
      options: {
        indexAxis: horizontal ? "y" : "x",
        responsive: true, maintainAspectRatio: false,
        interaction: { mode: "index", intersect: false },
        plugins: {
          legend: { display: legend, position: "top", align: "end", labels: { color: text, boxWidth: 10, boxHeight: 10, usePointStyle: true } },
          tooltip: { callbacks: { label: (c) => ` ${c.dataset.label}: ${c.formattedValue}${suffix}` } },
        },
        scales: {
          x: { stacked, grid: { color: horizontal ? grid : "transparent" }, ticks: { color: text + "99", maxRotation: 0, autoSkip: true, maxTicksLimit: 10 }, border: { display: false } },
          y: { stacked, beginAtZero: true, grid: { color: horizontal ? "transparent" : grid }, ticks: { color: text + "99", precision: 0 }, border: { display: false } },
        },
      },
    })
  }

  disconnect() {
    this.chart?.destroy()
    this.chart = null
  }
}
