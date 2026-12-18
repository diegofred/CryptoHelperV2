import { Controller } from "@hotwired/stimulus"

// Renders a JSON data payload as an Apache ECharts chart. The payload is
// server-rendered inside a <script type="application/json"> target; the
// controller initializes on connect, disposes on disconnect (Turbo-safe),
// and resizes with its container. Colors come from the shared --color-*
// design tokens, never hardcoded values.
export default class extends Controller {
  static targets = ["data"]

  async connect() {
    const points = this.parseData()
    if (!points || points.length < 2) return

    const echarts = await import("echarts")
    this.chart = echarts.init(this.element)
    this.chart.setOption(this.buildOption(points))

    this.observer = new ResizeObserver(() => this.chart && this.chart.resize())
    this.observer.observe(this.element)
  }

  disconnect() {
    if (this.observer) {
      this.observer.disconnect()
      this.observer = undefined
    }
    if (this.chart) {
      this.chart.dispose()
      this.chart = undefined
    }
  }

  parseData() {
    if (!this.hasDataTarget) return undefined
    try {
      return JSON.parse(this.dataTarget.textContent)
    } catch {
      return undefined
    }
  }

  token(name, fallback) {
    const value = getComputedStyle(document.documentElement).getPropertyValue(name).trim()
    return value || fallback
  }

  buildOption(points) {
    const text = this.token("--color-text", "#eef0f4")
    const muted = this.token("--color-muted", "#8a8f98")
    const line = this.token("--color-line", "#23252b")
    const positive = this.token("--color-positive", "#4cb782")

    return {
      animation: false,
      grid: { left: 8, right: 8, top: 16, bottom: 8, containLabel: true },
      tooltip: {
        trigger: "axis",
        backgroundColor: this.token("--color-surface", "#101113"),
        borderColor: line,
        textStyle: { color: text },
        valueFormatter: (value) => `${Number(value) > 0 ? "+" : ""}${Number(value).toFixed(2)}%`
      },
      xAxis: {
        type: "time",
        axisLine: { lineStyle: { color: line } },
        axisLabel: { color: muted, hideOverlap: true },
        splitLine: { show: false }
      },
      yAxis: {
        type: "value",
        axisLabel: { color: muted, formatter: (value) => `${value}%` },
        splitLine: { lineStyle: { color: line } }
      },
      series: [{
        type: "line",
        data: points.map((point) => [point.timestamp, point.roi]),
        symbolSize: 6,
        lineStyle: { color: positive, width: 2 },
        itemStyle: { color: positive },
        areaStyle: { color: positive, opacity: 0.08 },
        markLine: {
          silent: true,
          symbol: "none",
          label: { show: false },
          lineStyle: { color: muted, type: "dashed" },
          data: [{ yAxis: 0 }]
        }
      }]
    }
  }
}
