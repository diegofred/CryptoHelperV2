module ChartHelper
  # Serializes a series of { at: Time, roi: BigDecimal } points into a JSON
  # payload for the client-side chart: timestamps as ISO 8601, financial
  # values as decimal strings (never floats).
  def profitability_chart_data(series)
    ERB::Util.json_escape(series.map do |point|
      { timestamp: point[:at].iso8601, roi: point[:roi].to_s }
    end.to_json).html_safe
  end
end
