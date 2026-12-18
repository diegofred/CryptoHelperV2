require "rails_helper"

RSpec.describe ChartHelper do
  include described_class

  describe "#profitability_chart_data" do
    let(:series) do
      [
        { at: Time.zone.parse("2026-12-18T10:00:00"), roi: d("1.5") },
        { at: Time.zone.parse("2026-12-18T10:05:00"), roi: d("-0.25") },
        { at: Time.zone.parse("2026-12-18T10:10:00"), roi: d("2.0") }
      ]
    end

    it "serializes each point as timestamp plus decimal-string roi" do
      data = JSON.parse(profitability_chart_data(series))

      expect(data).to eq([
        { "timestamp" => "2026-12-18T10:00:00Z", "roi" => "1.5" },
        { "timestamp" => "2026-12-18T10:05:00Z", "roi" => "-0.25" },
        { "timestamp" => "2026-12-18T10:10:00Z", "roi" => "2.0" }
      ])
    end

    it "returns valid JSON" do
      expect { JSON.parse(profitability_chart_data(series)) }.not_to raise_error
    end

    it "never emits float representations of financial values" do
      payload = profitability_chart_data(series)

      expect(payload).not_to match(/\d\.\d+[eE]/)
      expect(payload).to include('"roi":"1.5"')
    end

    it "preserves the series order (oldest first)" do
      data = JSON.parse(profitability_chart_data(series))

      expect(data.first["timestamp"]).to be < data.last["timestamp"]
    end
  end
end
