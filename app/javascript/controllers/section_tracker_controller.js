import { Controller } from "@hotwired/stimulus"

// Reports how long each [data-track-section] stayed on screen, and the
// deepest one reached, to POST /t. A section counts while at least 40% of it,
// or 40% of the viewport, is covered by it — and only while the tab is visible.
export default class extends Controller {
  static values = { url: String }

  connect() {
    this.token = document.querySelector('meta[name="page-view-token"]')?.content
    if (!this.token) return
    this.sections = [...this.element.querySelectorAll("[data-track-section]")]
    this.visible = new Set()
    this.pending = {}
    this.depth = 0
    this.last = null
    this.tick = performance.now()
    this.observer = new IntersectionObserver((entries) => this.observe(entries), { threshold: [0, 0.2, 0.4, 0.6] })
    this.sections.forEach((section) => this.observer.observe(section))
    this.flushSoon = setInterval(() => this.flush(), 15000)
    this.onHide = () => { if (document.visibilityState === "hidden") this.flush() ; else this.tick = performance.now() }
    this.onLeave = () => this.flush()
    document.addEventListener("visibilitychange", this.onHide)
    window.addEventListener("pagehide", this.onLeave)
    document.addEventListener("turbo:before-visit", this.onLeave)
  }

  disconnect() {
    if (!this.token) return
    this.flush()
    this.observer.disconnect()
    clearInterval(this.flushSoon)
    document.removeEventListener("visibilitychange", this.onHide)
    window.removeEventListener("pagehide", this.onLeave)
    document.removeEventListener("turbo:before-visit", this.onLeave)
  }

  observe(entries) {
    this.accumulate()
    for (const entry of entries) {
      const viewport = entry.rootBounds?.height || window.innerHeight
      const covers = entry.intersectionRect.height / viewport
      const id = entry.target.dataset.trackSection
      if (entry.isIntersecting && (entry.intersectionRatio >= 0.4 || covers >= 0.4)) {
        this.visible.add(id)
        const position = this.sections.indexOf(entry.target) + 1
        if (position > this.depth) this.depth = position
        this.last = id
      } else {
        this.visible.delete(id)
      }
    }
  }

  accumulate() {
    const now = performance.now()
    const elapsed = now - this.tick
    this.tick = now
    if (document.visibilityState !== "visible" || elapsed > 60000) return
    for (const id of this.visible) this.pending[id] = (this.pending[id] || 0) + elapsed
  }

  flush() {
    this.accumulate()
    const sections = Object.entries(this.pending)
      .filter(([, ms]) => ms >= 250)
      .map(([id, ms]) => ({ id, ms: Math.round(ms), position: this.sections.findIndex((s) => s.dataset.trackSection === id) + 1 }))
    if (sections.length === 0 && !this.last) return
    const body = JSON.stringify({ token: this.token, sections, depth: this.depth, last: this.last })
    this.pending = {}
    navigator.sendBeacon(this.urlValue, new Blob([body], { type: "application/json" }))
  }
}
