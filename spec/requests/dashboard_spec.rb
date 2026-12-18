require "rails_helper"

RSpec.describe "Dashboard pages", type: :request do
  describe "GET / (overview)" do
    it "renders the overview metrics" do
      market = create(:market)
      create(:current_order_book, market: market, captured_at: 3.seconds.ago)
      create(:arbitrage_opportunity, net_roi: d("2.5"))

      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Markets monitored")
      expect(response.body).to include("live (WebSocket)")
      expect(response.body).to include("Historical profitability")
      expect(response.body).to include("BTC → CLP → ETH")
    end

    it "embeds the profitability chart payload when the series has at least two points" do
      create(:arbitrage_opportunity, net_roi: d("1.5"), detected_at: 2.minutes.ago)
      create(:arbitrage_opportunity, net_roi: d("-0.25"), detected_at: 1.minute.ago)

      get root_path

      expect(response.body).to include('type="application/json"')
      expect(response.body).to match(/"timestamp":"[^"]+"/)
      expect(response.body).to include('"roi":"1.5"')
      expect(response.body).to include('"roi":"-0.25"')
    end

    it "renders the chart empty state without a payload when the series has fewer than two points" do
      get root_path

      expect(response.body).to include("No profitability history yet")
      expect(response.body).not_to include('type="application/json"')
    end
  end

  describe "GET /settings" do
    it "renders configuration and system status" do
      get settings_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("MARKET_DATA_MAX_AGE_SECONDS")
      expect(response.body).to include("System status")
    end
  end

  describe "GET /markets" do
    it "still lists markets" do
      create(:market)

      get markets_path

      expect(response.body).to include("BTC-CLP")
    end
  end
end
