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
