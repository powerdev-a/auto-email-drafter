import { Controller } from "@hotwired/stimulus"

// Auto-dismisses a flash message after a short, calm delay.
export default class extends Controller {
  connect() {
    this.timeout = setTimeout(() => this.hide(), 4500)
  }

  disconnect() {
    clearTimeout(this.timeout)
  }

  hide() {
    this.element.style.transition = "opacity 0.4s ease"
    this.element.style.opacity = "0"
    setTimeout(() => this.element.remove(), 400)
  }
}
