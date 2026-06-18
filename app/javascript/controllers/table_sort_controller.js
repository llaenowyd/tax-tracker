import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [ "tbody" ]

  connect() {
    this.sortDirections = {} // maps columnIndex -> "asc" | "desc"
    
    // Initialize icons
    const headers = this.element.querySelectorAll("th[data-action*='table-sort#sort']")
    headers.forEach(th => {
      const iconSpan = th.querySelector(".sort-icon")
      if (iconSpan && !iconSpan.innerHTML) {
        iconSpan.innerHTML = " ↕"
      }
    })
  }

  sort(event) {
    const th = event.currentTarget
    const table = this.element
    const tbody = this.tbodyTarget || table.querySelector("tbody")
    const index = Array.from(th.parentNode.children).indexOf(th)
    const type = th.dataset.sortType || "string"
    
    const currentDirection = this.sortDirections[index]
    let newDirection = "asc"
    
    if (currentDirection === "asc") {
      newDirection = "desc"
    } else {
      newDirection = "asc"
    }
    
    this.sortDirections[index] = newDirection

    // Reset all other headers to neutral
    const headers = th.parentNode.querySelectorAll("th[data-action*='table-sort#sort']")
    headers.forEach((header) => {
      const globalIndex = Array.from(header.parentNode.children).indexOf(header)
      const iconSpan = header.querySelector(".sort-icon")
      if (iconSpan) {
        if (header === th) {
          iconSpan.innerHTML = newDirection === "asc" ? " ↑" : " ↓"
          iconSpan.style.color = "#2563eb" // Highlight active sort column icon
        } else {
          delete this.sortDirections[globalIndex]
          iconSpan.innerHTML = " ↕"
          iconSpan.style.color = ""
        }
      }
    })

    const rows = Array.from(tbody.querySelectorAll("tr"))

    rows.sort((rowA, rowB) => {
      const cellA = rowA.children[index].textContent.trim()
      const cellB = rowB.children[index].textContent.trim()

      if (type === "number") {
        const valA = parseFloat(cellA.replace(/[^0-9.-]/g, "")) || 0
        const valB = parseFloat(cellB.replace(/[^0-9.-]/g, "")) || 0
        return newDirection === "asc" ? valA - valB : valB - valA
      } else if (type === "date") {
        const valA = new Date(cellA)
        const valB = new Date(cellB)
        return newDirection === "asc" ? valA - valB : valB - valA
      } else {
        return newDirection === "asc"
          ? cellA.localeCompare(cellB, undefined, { numeric: true, sensitivity: 'base' })
          : cellB.localeCompare(cellA, undefined, { numeric: true, sensitivity: 'base' })
      }
    })

    // Re-append sorted rows to tbody
    rows.forEach(row => tbody.appendChild(row))
  }
}
