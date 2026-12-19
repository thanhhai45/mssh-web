import { Controller } from "@hotwired/stimulus"
import { detectOs } from "controllers/tabs_controller"

// Shows the download button for the visitor's own OS, when there is one.
export default class extends Controller {
  static targets = ["button", "fallback"]

  connect() {
    const os = detectOs()
    const match = this.buttonTargets.find((b) => b.dataset.os === os)
    if (!match) return
    match.classList.remove("hidden")
    this.fallbackTarget.classList.add("hidden")
  }
}
