import { Controller } from "@hotwired/stimulus"

// Screenshot gallery: a large image, thumbnails to switch, arrow keys, and a
// click on the large image opens it full size in a <dialog>.
export default class extends Controller {
  static targets = ["main", "caption", "thumb", "dialog", "dialogImage", "counter"]

  connect() { this.index = 0 }

  select(event) { this.show(Number(event.currentTarget.dataset.index)) }
  next() { this.show((this.index + 1) % this.thumbTargets.length) }
  previous() { this.show((this.index - 1 + this.thumbTargets.length) % this.thumbTargets.length) }

  key(event) {
    if (event.key === "ArrowRight") { event.preventDefault(); this.next() }
    if (event.key === "ArrowLeft") { event.preventDefault(); this.previous() }
  }

  show(index) {
    this.index = index
    const thumb = this.thumbTargets[index]
    this.mainTarget.srcset = thumb.dataset.srcset // empty when there is only one size
    this.mainTarget.src = thumb.dataset.src
    this.mainTarget.alt = thumb.dataset.caption
    this.captionTarget.textContent = thumb.dataset.caption
    if (this.hasCounterTarget) this.counterTarget.textContent = `${index + 1} / ${this.thumbTargets.length}`
    this.thumbTargets.forEach((t, i) => {
      t.setAttribute("aria-current", i === index)
      t.classList.toggle("ring-2", i === index)
      t.classList.toggle("opacity-60", i !== index)
    })
  }

  zoom() {
    this.dialogImageTarget.src = this.mainTarget.src
    this.dialogImageTarget.alt = this.mainTarget.alt
    this.dialogTarget.showModal()
  }
}
