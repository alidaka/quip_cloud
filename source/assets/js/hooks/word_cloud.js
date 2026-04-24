import cloud from "d3-cloud"

const COLORS = [
  "#e63946", "#457b9d", "#2a9d8f", "#e9c46a", "#f4a261",
  "#6d6875", "#b5838d", "#264653", "#e76f51", "#a8dadc",
]

function colorFor(text) {
  let hash = 0
  for (let i = 0; i < text.length; i++) {
    hash = (Math.imul(31, hash) + text.charCodeAt(i)) | 0
  }
  return COLORS[Math.abs(hash) % COLORS.length]
}

function sizeFor(count, minCount, maxCount) {
  if (maxCount === minCount) return 28
  const t = (count - minCount) / (maxCount - minCount)
  // Square-root scale so high counts don't completely dominate
  return Math.round(14 + Math.pow(t, 0.5) * 60)
}

const WordCloud = {
  mounted() {
    this._pendingRender = null
    this._scheduleRender()

    // Re-render on container resize
    this._observer = new ResizeObserver(() => this._scheduleRender())
    this._observer.observe(this.el)
  },

  updated() {
    this._scheduleRender()
  },

  destroyed() {
    if (this._observer) this._observer.disconnect()
    if (this._layout) this._layout.stop()
  },

  _scheduleRender() {
    // Debounce rapid updates (e.g. resize + data change firing together)
    if (this._pendingRender) clearTimeout(this._pendingRender)
    this._pendingRender = setTimeout(() => this._render(), 30)
  },

  _render() {
    const phrases = JSON.parse(this.el.dataset.phrases || "[]")
    const width = this.el.clientWidth || 800
    const height = this.el.clientHeight || 500

    if (phrases.length === 0) {
      this.el.innerHTML =
        `<div style="display:flex;align-items:center;justify-content:center;height:100%;opacity:0.4;font-size:1rem;">
          No phrases yet — add one below!
        </div>`
      return
    }

    const counts = phrases.map(p => p.count)
    const maxCount = Math.max(...counts)
    const minCount = Math.min(...counts)

    if (this._layout) this._layout.stop()

    const self = this

    this._layout = cloud()
      .size([width, height])
      .words(
        phrases.map(p => ({
          text: p.text,
          size: sizeFor(p.count, minCount, maxCount),
          id: p.id,
          count: p.count,
        }))
      )
      .padding(5)
      .rotate(() => [0, 0, 0, -30, 30][Math.floor(Math.random() * 5)])
      .font("system-ui, sans-serif")
      .fontSize(d => d.size)
      .on("end", words => {
        const svg = document.createElementNS("http://www.w3.org/2000/svg", "svg")
        svg.setAttribute("width", "100%")
        svg.setAttribute("height", "100%")
        svg.setAttribute("viewBox", `${-width / 2} ${-height / 2} ${width} ${height}`)
        svg.style.display = "block"

        words.forEach(word => {
          const text = document.createElementNS("http://www.w3.org/2000/svg", "text")
          text.setAttribute("text-anchor", "middle")
          text.setAttribute(
            "transform",
            `translate(${word.x},${word.y}) rotate(${word.rotate})`
          )
          text.setAttribute("font-size", `${word.size}px`)
          text.setAttribute("font-family", "system-ui, sans-serif")
          text.setAttribute("fill", colorFor(word.text))
          text.style.cursor = "pointer"
          text.style.userSelect = "none"
          text.style.transition = "opacity 0.12s"
          text.textContent = word.text

          // Tooltip showing current count
          const title = document.createElementNS("http://www.w3.org/2000/svg", "title")
          title.textContent = `${word.text} — ${word.count} occurrence${word.count !== 1 ? "s" : ""}. Click to +1.`
          text.appendChild(title)

          text.addEventListener("mouseenter", () => { text.style.opacity = "0.6" })
          text.addEventListener("mouseleave", () => { text.style.opacity = "1" })
          text.addEventListener("click", () => {
            self.pushEvent("increment", { id: String(word.id) })
            // Briefly flash to acknowledge the click
            text.style.opacity = "0.3"
            setTimeout(() => { text.style.opacity = "1" }, 200)
          })

          svg.appendChild(text)
        })

        self.el.innerHTML = ""
        self.el.appendChild(svg)
      })
      .start()
  },
}

export default WordCloud
