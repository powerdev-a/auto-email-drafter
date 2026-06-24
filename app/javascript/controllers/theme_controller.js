import { Controller } from "@hotwired/stimulus"

// Toggles light/dark mode and remembers the choice. The pre-paint inline
// script in the layout applies the saved theme before first render.
export default class extends Controller {
  static targets = ["sunIcon", "moonIcon"]

  connect() {
    this.render()
  }

  toggle() {
    const isDark = document.documentElement.classList.toggle("dark")
    try {
      localStorage.setItem("theme", isDark ? "dark" : "light")
    } catch (e) {}
    this.render()
  }

  render() {
    const isDark = document.documentElement.classList.contains("dark")
    if (this.hasSunIconTarget) this.sunIconTarget.classList.toggle("hidden", !isDark)
    if (this.hasMoonIconTarget) this.moonIconTarget.classList.toggle("hidden", isDark)
  }
}
