require "rails_helper"

RSpec.describe Simulations::Create do
  subject(:service) { described_class.new(quotation_validator: quotation_validator) }

  let(:quotation_validator) do
    validator = Simulations::QuotationValidator.new(quotations: quotations_double)
    allow(quotations_double).to receive(:fetch).and_return(
      Exchanges::Buda::QuotationData.new(
        market_id: "BTC-CLP", type: "ask_given_size", amount: d("1"),
        gross_exchanged: d("100"), fee: d("0.8"), net_received: d("99.2"), incomplete?: false
      )
    )
    validator
  end
  let(:quotations_double) { instance_double(Exchanges::Buda::Quotations) }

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

  it "persists a completed simulation with execution details" do
    simulation = service.call(opportunity: opportunity, capital: d("1"))

    expect(simulation).to be_persisted
    expect(simulation.status).to eq("completed")
    expect(simulation.initial_amount).to eq(d("1"))
    expect(simulation.final_amount).to be_present
    expect(simulation.net_profit).to be_negative
    expect(simulation.market_data_timestamp).to be_present
    expect(simulation.execution_details["legs"].size).to eq(2)
    expect(simulation.execution_details["assumptions"]["books"]).to have_key("BTC-CLP")
    validation = simulation.execution_details["quotation_validation"]
    expect(validation.size).to eq(2)
    expect(validation.first["buda_output"]).to be_present
    expect(validation.first["delta_percentage"]).to be_present
  end

  it "records a failed simulation when data is missing" do
    CurrentOrderBook.where(market: market).delete_all

    simulation = service.call(opportunity: opportunity, capital: d("1"))

    expect(simulation.status).to eq("failed")
    expect(simulation.execution_details["invalid_reason"]).to eq("missing_market_data")
  end

  it "keeps profit metrics nil for cross-market simulations" do
    cross = create(:arbitrage_opportunity, exchange: exchange, strategy: "cross_market",
                                           fingerprint: "cross_market:CLP>ETH>BTC",
                                           initial_currency: "CLP",
                                           cycle: {
                                             "path" => %w[CLP ETH BTC],
                                             "indirect_market_ids" => %w[ETH-CLP ETH-BTC]
                                           })
    eth_clp = create(:market, exchange: exchange, market_id: "ETH-CLP", base_currency: "ETH")
    eth_btc = create(:market, exchange: exchange, market_id: "ETH-BTC", base_currency: "ETH", quote_currency: "BTC")
    create(:current_order_book, market: eth_clp, bids: [ [ "18900", "1000" ] ], asks: [ [ "19000", "1000" ] ])
    create(:current_order_book, market: eth_btc, bids: [ [ "0.188", "100" ] ], asks: [ [ "0.19", "100" ] ])

    simulation = service.call(opportunity: cross, capital: d("100000"))

    expect(simulation.status).to eq("completed")
    expect(simulation.net_profit).to be_nil
    expect(simulation.net_roi).to be_nil
    expect(simulation.final_amount).to be_present
  end
end
