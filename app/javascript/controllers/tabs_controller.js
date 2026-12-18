import { Controller } from "@hotwired/stimulus"

// Accessible tabs. With data-tabs-detect-os-value, starts on the visitor's OS.
export default class extends Controller {
  static targets = ["tab", "panel"]
  static values = { detectOs: Boolean }

  connect() {
    let start = this.tabTargets.findIndex((t) => t.getAttribute("aria-selected") === "true")
    if (this.detectOsValue) {
      const os = detectOs()
      const found = this.tabTargets.findIndex((t) => t.dataset.os === os)
      if (found >= 0) start = found
    }
    this.show(Math.max(0, start))
  }

  select(event) { this.show(this.tabTargets.indexOf(event.currentTarget)) }

  key(event) {
    const i = this.tabTargets.indexOf(event.currentTarget)
    if (event.key === "ArrowRight") this.show((i + 1) % this.tabTargets.length, true)
    if (event.key === "ArrowLeft") this.show((i - 1 + this.tabTargets.length) % this.tabTargets.length, true)
  }

  show(index, focus = false) {
    this.tabTargets.forEach((tab, i) => {
      const on = i === index
      tab.setAttribute("aria-selected", on)
      tab.tabIndex = on ? 0 : -1
      tab.classList.toggle("tab-active", on)
      if (on && focus) tab.focus()
    })
    this.panelTargets.forEach((panel, i) => { panel.hidden = i !== index })
  }
}

export function detectOs() {
  const platform = (navigator.userAgentData?.platform || navigator.platform || "").toLowerCase()
  const ua = navigator.userAgent.toLowerCase()
  if (platform.includes("mac") || ua.includes("mac os")) return "macos"
  if (platform.includes("win") || ua.includes("windows")) return "windows"
  if (platform.includes("linux") || ua.includes("linux")) return "linux"
  return null
}
