import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["menu", "menuButton"]

  toggleTheme() {
    const next = document.documentElement.dataset.theme === "msshlight" ? "msshdark" : "msshlight"
    document.documentElement.dataset.theme = next
    localStorage.setItem("mssh-web-theme", next)
  }

  toggleMenu() {
    const open = this.menuTarget.classList.toggle("hidden") === false
    this.menuButtonTarget.setAttribute("aria-expanded", open)
  }
}
