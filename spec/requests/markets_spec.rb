require "rails_helper"

RSpec.describe "Markets page", type: :request do
  it "lists active markets with latest snapshot data" do
    market = create(:market)
    create(:market_snapshot, market: market, captured_at: 5.seconds.ago)
    create(:market, market_id: "ETH-CLP", base_currency: "ETH")

    get markets_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("BTC-CLP").and include("ETH-CLP")
    expect(response.body).to include("879658.0")
    expect(response.body).to include("no data collected yet")
  end
end
