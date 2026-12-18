require "rails_helper"

RSpec.describe "Opportunities pages", type: :request do
  describe "GET /opportunities" do
    it "lists active opportunities" do
      create(:arbitrage_opportunity, cycle: { "nodes" => %w[BTC CLP ETH], "legs" => [] })
      create(:arbitrage_opportunity, status: "expired", expired_at: 1.minute.ago,
                                     fingerprint: "triangular:OLD")

      get opportunities_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("BTC → CLP → ETH")
      expect(response.body).not_to include("triangular:OLD")
    end

    it "lists expired opportunities in history view" do
      create(:arbitrage_opportunity, status: "expired", expired_at: 1.minute.ago,
                                     fingerprint: "triangular:OLD",
                                     cycle: { "nodes" => %w[BTC CLP], "legs" => [] })

      get opportunities_path(history: true)

      expect(response.body).to include("BTC → CLP")
    end
  end

  describe "GET /opportunities/:id" do
    it "shows the leg breakdown for cycle opportunities" do
      opportunity = create(:arbitrage_opportunity, cycle: {
        "nodes" => %w[BTC CLP ETH],
        "legs" => [
          { "market_id" => "BTC-CLP", "side" => "sell", "from_currency" => "BTC",
            "to_currency" => "CLP", "input_amount" => "10", "output_amount" => "1050000",
            "fee_amount" => "1050", "effective_price" => "105000", "slippage" => "0",
            "levels_consumed" => 1 }
        ]
      })

      get opportunity_path(opportunity)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("BTC-CLP")
      expect(response.body).to include("105000")
      expect(response.body).to include("Conversion legs")
    end

    it "shows the rate comparison for cross-market opportunities" do
      opportunity = create(:arbitrage_opportunity, strategy: "cross_market",
                                                   fingerprint: "cross_market:CLP>ETH>BTC",
                                                   cycle: {
                                                     "path" => %w[CLP ETH BTC],
                                                     "direct_market_id" => "BTC-CLP",
                                                     "indirect_market_ids" => %w[ETH-CLP ETH-BTC],
                                                     "direct_rate" => "0.0000095",
                                                     "indirect_rate" => "0.0000099",
                                                     "advantage_percentage" => "3.99"
                                                   },
                                                   net_profit: nil, net_roi: nil)

      get opportunity_path(opportunity)

      expect(response.body).to include("Rate comparison")
      expect(response.body).to include("3.99")
    end
  end
end
