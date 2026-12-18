require "rails_helper"

RSpec.describe "Simulations pages", type: :request do
  let(:exchange) { create(:exchange, slug: "buda", name: "Buda.com") }
  let(:market) { create(:market, exchange: exchange, market_id: "BTC-CLP") }
  let(:opportunity) do
    create(:arbitrage_opportunity, exchange: exchange, strategy: "intra_market_spread",
                                   fingerprint: "intra_market_spread:BTC>CLP",
                                   initial_currency: "BTC",
                                   cycle: {
                                     "nodes" => %w[BTC CLP],
                                     "legs" => [
                                       { "market_id" => "BTC-CLP", "side" => "sell",
                                         "from_currency" => "BTC", "to_currency" => "CLP" },
                                       { "market_id" => "BTC-CLP", "side" => "buy",
                                         "from_currency" => "CLP", "to_currency" => "BTC" }
                                     ]
                                   })
  end

  before do
    create(:current_order_book, market: market, bids: [ [ "105000", "100" ] ], asks: [ [ "105100", "100" ] ])
  end

  describe "GET /simulations/new" do
    it "shows the simulation form with active opportunities" do
      opportunity

      get new_simulation_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("intra_market_spread")
      expect(response.body).to include("Initial capital")
    end
  end

  describe "POST /simulations" do
    it "creates a simulation and redirects to its page" do
      stub_request(:post, "https://www.buda.com/api/v2/markets/btc-clp/quotations")
        .to_return(status: 200, body: {
          "quotation" => {
            "amount" => [ "1.0", "BTC" ], "base_exchanged" => [ "1.0", "BTC" ],
            "fee" => [ "0.8", "CLP" ], "incomplete" => false,
            "quote_balance_change" => [ "99.2", "CLP" ], "quote_exchanged" => [ "100.0", "CLP" ],
            "type" => "ask_given_size"
          }
        }.to_json, headers: { "Content-Type" => "application/json" })

      expect do
        post simulations_path, params: {
          arbitrage_opportunity_id: opportunity.id,
          capital: "1"
        }
      end.to change(ArbitrageSimulation, :count).by(1)

      expect(response).to redirect_to(simulation_path(ArbitrageSimulation.last))
    end

    it "rejects invalid capital" do
      expect do
        post simulations_path, params: {
          arbitrage_opportunity_id: opportunity.id,
          capital: "not-a-number"
        }
      end.not_to change(ArbitrageSimulation, :count)

      expect(response).to redirect_to(new_simulation_path)
      follow_redirect!
      expect(response.body).to include("Simulation failed")
    end
  end

  describe "GET /simulations/:id" do
    it "shows the simulation report" do
      simulation = create(:arbitrage_simulation, arbitrage_opportunity: opportunity,
                                                 execution_details: {
                                                   "legs" => [ { "market_id" => "BTC-CLP", "side" => "sell",
                                                                "from_currency" => "BTC", "to_currency" => "CLP",
                                                                "input_amount" => "1", "output_amount" => "104916" } ],
                                                   "assumptions" => { "books" => { "BTC-CLP" => Time.current.iso8601 } }
                                                 })

      get simulation_path(simulation)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Execution legs")
      expect(response.body).to include("104916")
      expect(response.body).to include("Market data used")
    end
  end

  describe "GET /simulations" do
    it "lists simulation history" do
      create(:arbitrage_simulation, arbitrage_opportunity: opportunity)

      get simulations_path

      expect(response.body).to include("BTC → CLP")
    end
  end
end
