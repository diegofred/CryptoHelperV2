module ChartHelper
  # Renders a dependency-free SVG line chart for a series of
  # { at: Time, roi: BigDecimal } points, with a zero baseline.
  def profitability_chart_svg(series, width: 640, height: 180)
    return empty_chart(width, height) if series.size < 2

    rois = series.map { |point| point[:roi].to_f }
    times = series.map { |point| point[:at].to_f }
    min_roi = [ rois.min, 0 ].min
    max_roi = [ rois.max, 0 ].max
    range = (max_roi - min_roi).zero? ? 1 : max_roi - min_roi

    padding = 10
    plot_width = width - (padding * 2)
    plot_height = height - (padding * 2)

    points = series.each_with_index.map do |point, index|
      x = padding + (plot_width * index / (series.size - 1.0))
      y = padding + plot_height * (1 - (point[:roi].to_f - min_roi) / range)
      format("%.1f,%.1f", x, y)
    end

    zero_y = padding + plot_height * (1 - (0 - min_roi) / range)
    first_time = Time.at(times.min).strftime("%H:%M")
    last_time = Time.at(times.max).strftime("%H:%M")

    safe_svg <<~SVG
      <svg viewBox="0 0 #{width} #{height}" class="chart" role="img" aria-label="Historical profitability">
        <line x1="#{padding}" y1="#{zero_y}" x2="#{width - padding}" y2="#{zero_y}"
              style="stroke: var(--color-line)" stroke-dasharray="4 3" stroke-width="1" />
        <polyline fill="none" style="stroke: var(--color-positive)" stroke-width="2"
                  points="#{points.join(' ')}" />
        <text x="#{padding}" y="#{height - 1}" style="fill: var(--color-muted)" font-size="10">#{first_time}</text>
        <text x="#{width - padding}" y="#{height - 1}" style="fill: var(--color-muted)" font-size="10" text-anchor="end">#{last_time}</text>
        <text x="#{padding}" y="#{padding + 8}" style="fill: var(--color-muted)" font-size="10">#{format('%.2f%%', max_roi)}</text>
      </svg>
    SVG
  end

  private

  def empty_chart(width, height)
    safe_svg <<~SVG
      <svg viewBox="0 0 #{width} #{height}" class="chart">
        <text x="#{width / 2}" y="#{height / 2}" style="fill: var(--color-muted)" text-anchor="middle">No profitability history yet</text>
      </svg>
    SVG
  end

  def safe_svg(svg)
    svg.html_safe
  end
end
