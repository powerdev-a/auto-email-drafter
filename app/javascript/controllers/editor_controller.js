import { Controller } from "@hotwired/stimulus"

// Inline draft editor: auto-grows, shows a live word count, and quietly
// autosaves edits so the feedback loop captures the user's real wording.
export default class extends Controller {
  static targets = ["textarea", "count"]
  static values = { url: String }

  connect() {
    this.resize()
    this.updateCount()
  }

  input() {
    this.resize()
    this.updateCount()
    this.scheduleSave()
  }

  resize() {
    const el = this.textareaTarget
    el.style.height = "auto"
    el.style.height = `${el.scrollHeight}px`
  }

  updateCount() {
    if (!this.hasCountTarget) return
    const words = this.textareaTarget.value.trim().split(/\s+/).filter(Boolean).length
    this.countTarget.textContent = `${words} ${words === 1 ? "word" : "words"}`
  }

  scheduleSave() {
    clearTimeout(this.saveTimeout)
    this.saveTimeout = setTimeout(() => this.save(), 900)
  }

  async save() {
    if (!this.hasUrlValue) return
    const token = document.querySelector('meta[name="csrf-token"]')?.content
    try {
      await fetch(this.urlValue, {
        method: "PATCH",
        headers: {
          "Content-Type": "application/json",
          "X-CSRF-Token": token,
          "Accept": "application/json"
        },
        body: JSON.stringify({ draft: { final_body: this.textareaTarget.value } })
      })
    } catch (e) {}
  }
}
