require "rails_helper"

RSpec.describe Dashboard::StatsBuilder do
  subject(:builder) { described_class.new }

  describe "#build" do
    it "aggregates overview metrics" do
      create(:market)
      create(:market, market_id: "ETH-CLP", base_currency: "ETH")
      opportunity = create(:arbitrage_opportunity, net_roi: d("3.5"))

      stats = builder.build

      expect(stats.markets_monitored).to eq(2)
      expect(stats.active_opportunities).to eq(1)
      expect(stats.best_roi_opportunity).to eq(opportunity)
      expect(stats.recent_opportunities).to eq([ opportunity ])
      expect(stats.profitability_series).to eq([ { at: opportunity.detected_at, roi: d("3.5") } ])
    end

    it "excludes cross-market opportunities from the profitability series" do
      create(:arbitrage_opportunity, strategy: "cross_market", net_roi: nil)

      expect(builder.build.profitability_series).to be_empty
    end

    it "reports live status when current books are fresh" do
      create(:current_order_book, captured_at: 5.seconds.ago)

      expect(builder.build.market_data_status).to eq(:live)
    end

    it "reports REST fallback when only tickers are fresh" do
      create(:market_snapshot, captured_at: 30.seconds.ago)

      expect(builder.build.market_data_status).to eq(:rest_fallback)
    end

    it "reports down when no data is fresh" do
      create(:current_order_book, captured_at: 1.hour.ago)

      expect(builder.build.market_data_status).to eq(:down)
    end
  end
end
