require "rails_helper"

RSpec.describe Simulations::QuotationValidator do
  subject(:validator) { described_class.new(quotations: quotations) }

  let(:quotations) { instance_double(Exchanges::Buda::Quotations) }

  def sell_step
    Arbitrage::ConversionStep.new(
      market_id: "BTC-CLP", from_currency: "BTC", to_currency: "CLP", side: :sell,
      levels: [ [ d("100"), d("10") ] ], fee_rate: d("0.008"),
      minimum_order_amount: nil, base_currency: "BTC"
    )
  end

  def sell_outcome
    Arbitrage::OrderBookSimulator.new.convert(sell_step, d("1"))
  end

  it "compares the simulated output against Buda's quotation" do
    allow(quotations).to receive(:fetch).with("BTC-CLP", "ask_given_size", d("1")).and_return(
      Exchanges::Buda::QuotationData.new(
        market_id: "BTC-CLP", type: "ask_given_size", amount: d("1"),
        gross_exchanged: d("100"), fee: d("0.8"), net_received: d("99.2"), incomplete?: false
      )
    )

    entries = validator.validate([ sell_step ], [ sell_outcome ])

    entry = entries.first
    expect(entry["market_id"]).to eq("BTC-CLP")
    expect(entry["quotation_type"]).to eq("ask_given_size")
    expect(entry["simulated_output"]).to eq(entry["buda_output"])
    expect(BigDecimal(entry["delta_percentage"])).to eq(d("0"))
    expect(entry["incomplete"]).to be(false)
  end

  it "reports the delta when Buda's price differs" do
    allow(quotations).to receive(:fetch).and_return(
      Exchanges::Buda::QuotationData.new(
        market_id: "BTC-CLP", type: "ask_given_size", amount: d("1"),
        gross_exchanged: d("100"), fee: d("0.8"), net_received: d("98"), incomplete?: false
      )
    )

    entry = validator.validate([ sell_step ], [ sell_outcome ]).first

    expect(BigDecimal(entry["delta_percentage"])).to be > BigDecimal("1")
  end

  it "degrades gracefully on API errors" do
    allow(quotations).to receive(:fetch).and_raise(Exchanges::Buda::ApiError, "500")

    entry = validator.validate([ sell_step ], [ sell_outcome ]).first

    expect(entry["error"]).to be_present
    expect(entry["buda_output"]).to be_nil
  end
end
