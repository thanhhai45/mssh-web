import { Controller } from "@hotwired/stimulus"

// Previews the images picked for feedback, and refuses what the server would.
export default class extends Controller {
  static targets = ["input", "previews", "error"]
  static values = { max: Number, maxBytes: Number }

  change() {
    const files = [...this.inputTarget.files]
    const problems = []
    if (files.length > this.maxValue) problems.push(`Pick at most ${this.maxValue} images.`)
    files.forEach((f) => {
      if (!f.type.startsWith("image/")) problems.push(`${f.name} is not an image.`)
      if (f.size > this.maxBytesValue) problems.push(`${f.name} is larger than ${Math.round(this.maxBytesValue / 1048576)} MB.`)
    })
    this.errorTarget.textContent = problems.join(" ")
    this.errorTarget.hidden = problems.length === 0
    if (problems.length) this.inputTarget.value = ""
    this.previewsTarget.replaceChildren(...(problems.length ? [] : files).map((file) => {
      const figure = document.createElement("figure")
      figure.className = "relative overflow-hidden rounded-lg border border-base-300 bg-base-300"
      const img = document.createElement("img")
      img.src = URL.createObjectURL(file)
      img.alt = file.name
      img.className = "h-24 w-full object-cover"
      img.onload = () => URL.revokeObjectURL(img.src)
      const caption = document.createElement("figcaption")
      caption.className = "truncate px-2 py-1 text-xs text-base-content/70"
      caption.textContent = file.name
      figure.append(img, caption)
      return figure
    }))
  }
}
