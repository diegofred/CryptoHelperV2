require "rails_helper"

RSpec.describe Simulations::Runner do
  subject(:runner) { described_class.new }

  let(:exchange) { create(:exchange, slug: "buda", name: "Buda.com") }
  let(:btc_clp) { create(:market, exchange: exchange, market_id: "BTC-CLP", taker_fee: d("0.8")) }
  let(:eth_clp) { create(:market, exchange: exchange, market_id: "ETH-CLP", base_currency: "ETH", taker_fee: d("0.8")) }
  let(:eth_btc) { create(:market, exchange: exchange, market_id: "ETH-BTC", base_currency: "ETH", quote_currency: "BTC", taker_fee: d("0.8")) }

  let(:opportunity) do
    create(:arbitrage_opportunity, exchange: exchange, strategy: "triangular",
                                   fingerprint: "triangular:BTC>CLP>ETH",
                                   cycle: {
                                     "nodes" => %w[BTC CLP ETH],
                                     "legs" => [
                                       { "market_id" => "BTC-CLP", "side" => "sell",
                                         "from_currency" => "BTC", "to_currency" => "CLP" },
                                       { "market_id" => "ETH-CLP", "side" => "buy",
                                         "from_currency" => "CLP", "to_currency" => "ETH" },
                                       { "market_id" => "ETH-BTC", "side" => "sell",
                                         "from_currency" => "ETH", "to_currency" => "BTC" }
                                     ]
                                   })
  end

  before do
    create(:current_order_book, market: btc_clp, bids: [ [ "105000", "100" ] ], asks: [ [ "105100", "100" ] ],
                                captured_at: 3.seconds.ago)
    create(:current_order_book, market: eth_clp, bids: [ [ "18900", "1000" ] ], asks: [ [ "19000", "1000" ] ],
                                captured_at: 2.seconds.ago)
    create(:current_order_book, market: eth_btc, bids: [ [ "0.188", "100" ] ], asks: [ [ "0.19", "100" ] ],
                                captured_at: 1.second.ago)
  end

  it "re-evaluates the route with the requested capital" do
    result = runner.run(opportunity: opportunity, capital: d("0.1"))

    expect(result.evaluation).to be_valid
    expect(result.evaluation.initial_amount).to eq(d("0.1"))
    expect(result.evaluation.final_amount).to be > d("0.1")
  end

  it "retains the oldest book timestamp as the market data timestamp" do
    result = runner.run(opportunity: opportunity, capital: d("0.1"))

    books = result.books_used
    expect(result.market_data_timestamp).to eq(books.values.map(&:captured_at).min)
  end

  it "applies the market taker fees by default" do
    result = runner.run(opportunity: opportunity, capital: d("0.1"))

    fee_rates = result.evaluation.steps.map(&:fee_rate)
    expect(fee_rates).to all(eq(d("0.008")))
  end

  it "honors a fee override across all legs" do
    result = runner.run(opportunity: opportunity, capital: d("0.1"), fee_override: "0.4")

    expect(result.evaluation.steps.map(&:fee_rate)).to all(eq(d("0.004")))
  end

  it "fails with missing_market_data when a leg has no book" do
    CurrentOrderBook.where(market: eth_btc).delete_all

    result = runner.run(opportunity: opportunity, capital: d("0.1"))

    expect(result.evaluation).not_to be_valid
    expect(result.evaluation.invalid_reason).to eq(:missing_market_data)
    expect(result.market_data_timestamp).to be_nil
  end

  context "with a cross-market opportunity" do
    let(:cross_opportunity) do
      create(:arbitrage_opportunity, exchange: exchange, strategy: "cross_market",
                                     fingerprint: "cross_market:CLP>ETH>BTC",
                                     initial_currency: "CLP",
                                     cycle: {
                                       "path" => %w[CLP ETH BTC],
                                       "indirect_market_ids" => %w[ETH-CLP ETH-BTC],
                                       "direct_market_id" => "BTC-CLP"
                                     })
    end

    it "derives the side of each leg from the market orientation" do
      result = runner.run(opportunity: cross_opportunity, capital: d("100000"))

      expect(result.evaluation).to be_valid
      sides = result.evaluation.steps.map(&:side)
      expect(sides).to eq(%i[buy sell])
      expect(result.evaluation.final_currency).to eq("BTC")
    end
  end
end
