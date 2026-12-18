import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { text: String }
  static targets = ["label"]

  async copy() {
    try {
      await navigator.clipboard.writeText(this.textValue)
      if (this.hasLabelTarget) {
        const before = this.labelTarget.textContent
        this.labelTarget.textContent = "Copied"
        setTimeout(() => { this.labelTarget.textContent = before }, 1500)
      }
    } catch { /* clipboard refused: the text is still selectable */ }
  }
}
