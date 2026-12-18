require "rails_helper"

RSpec.describe ChartHelper do
  include described_class

  describe "#profitability_chart_svg" do
    it "renders an SVG polyline for a series" do
      series = [
        { at: 2.minutes.ago, roi: d("1.5") },
        { at: 1.minute.ago, roi: d("-0.5") },
        { at: Time.current, roi: d("2.0") }
      ]

      svg = profitability_chart_svg(series)

      expect(svg).to include("<svg")
      expect(svg).to include("<polyline")
      expect(svg).to include("stroke-dasharray")
    end

    it "renders a placeholder without enough data" do
      svg = profitability_chart_svg([ { at: Time.current, roi: d("1") } ])

      expect(svg).to include("No profitability history yet")
    end
  end
end
