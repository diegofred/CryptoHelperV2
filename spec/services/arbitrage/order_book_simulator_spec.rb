require "rails_helper"

RSpec.describe Arbitrage::OrderBookSimulator do
  subject(:simulator) { described_class.new }

  def sell_step(levels, fee_rate: "0", min_order: nil)
    Arbitrage::ConversionStep.new(
      market_id: "BTC-CLP", from_currency: "BTC", to_currency: "CLP", side: :sell,
      levels: levels(levels), fee_rate: d(fee_rate), minimum_order_amount: min_order && d(min_order),
      base_currency: "BTC"
    )
  end

  def buy_step(levels, fee_rate: "0", min_order: nil)
    Arbitrage::ConversionStep.new(
      market_id: "BTC-CLP", from_currency: "CLP", to_currency: "BTC", side: :buy,
      levels: levels(levels), fee_rate: d(fee_rate), minimum_order_amount: min_order && d(min_order),
      base_currency: "BTC"
    )
  end

  describe "#convert selling into bids" do
    it "fills from the best price and applies no fee when fee is zero" do
      outcome = simulator.convert(sell_step([ [ "100", "10" ], [ "99", "10" ] ]), d("5"))

      expect(outcome).to be_valid
      expect(outcome.output_amount).to eq(d("500"))
      expect(outcome.effective_price).to eq(d("100"))
      expect(outcome.slippage).to eq(d("0"))
      expect(outcome.levels_consumed).to eq(1)
    end

    it "consumes multiple levels and computes slippage" do
      outcome = simulator.convert(sell_step([ [ "100", "10" ], [ "99", "10" ] ]), d("15"))

      expect(outcome.gross_output).to eq(d("1495"))
      expect(outcome.effective_price).to eq(d("1495") / d("15"))
      expect(outcome.slippage).to be_within(d("1e-25")).of(d("1") / d("300"))
      expect(outcome.levels_consumed).to eq(2)
    end

    it "applies the taker fee to the received amount" do
      outcome = simulator.convert(sell_step([ [ "100", "10" ] ], fee_rate: "0.008"), d("10"))

      expect(outcome.gross_output).to eq(d("1000"))
      expect(outcome.fee_amount).to eq(d("8"))
      expect(outcome.output_amount).to eq(d("992"))
    end

    it "rejects amounts below the minimum order" do
      outcome = simulator.convert(sell_step([ [ "100", "10" ] ], min_order: "1"), d("0.5"))

      expect(outcome).not_to be_valid
      expect(outcome.invalid_reason).to eq(:below_minimum_order)
    end

    it "rejects amounts exceeding available liquidity" do
      outcome = simulator.convert(sell_step([ [ "100", "10" ], [ "99", "10" ] ]), d("25"))

      expect(outcome).not_to be_valid
      expect(outcome.invalid_reason).to eq(:insufficient_liquidity)
    end
  end

  describe "#convert buying from asks" do
    it "buys from the best ask and computes the effective price" do
      outcome = simulator.convert(buy_step([ [ "101", "10" ], [ "102", "10" ] ]), d("1010"))

      expect(outcome).to be_valid
      expect(outcome.gross_output).to eq(d("10"))
      expect(outcome.effective_price).to eq(d("101"))
      expect(outcome.slippage).to eq(d("0"))
    end

    it "partially consumes a level when the quote runs out" do
      outcome = simulator.convert(buy_step([ [ "100", "1" ], [ "102", "10" ] ]), d("150"))

      expect(outcome.gross_output).to eq(d("1") + d("50") / d("102"))
      expect(outcome.slippage).to be_within(d("1e-25")).of(d("1") / d("152"))
    end

    it "applies the fee to the base currency received" do
      outcome = simulator.convert(buy_step([ [ "100", "10" ] ], fee_rate: "0.008"), d("1000"))

      expect(outcome.gross_output).to eq(d("10"))
      expect(outcome.fee_amount).to eq(d("0.08"))
      expect(outcome.output_amount).to eq(d("9.92"))
    end

    it "rejects when the resulting base amount is below the minimum order" do
      outcome = simulator.convert(buy_step([ [ "100", "10" ] ], min_order: "1"), d("50"))

      expect(outcome).not_to be_valid
      expect(outcome.invalid_reason).to eq(:below_minimum_order)
    end

    it "rejects when the quote exceeds available liquidity" do
      outcome = simulator.convert(buy_step([ [ "100", "10" ], [ "102", "10" ] ]), d("5000"))

      expect(outcome).not_to be_valid
      expect(outcome.invalid_reason).to eq(:insufficient_liquidity)
    end
  end

  it "rejects conversions against an empty book" do
    outcome = simulator.convert(sell_step([]), d("1"))

    expect(outcome).not_to be_valid
    expect(outcome.invalid_reason).to eq(:empty_order_book)
  end

  describe "#marginal_rate" do
    it "returns the fee-adjusted best bid for sells" do
      expect(simulator.marginal_rate(sell_step([ [ "100", "10" ] ], fee_rate: "0.008"))).to eq(d("99.2"))
    end

    it "returns the fee-adjusted inverse best ask for buys" do
      expect(simulator.marginal_rate(buy_step([ [ "50", "10" ] ], fee_rate: "0.008"))).to eq(d("0.992") / d("50"))
    end

    it "returns nil for an empty book" do
      expect(simulator.marginal_rate(sell_step([]))).to be_nil
    end
  end
end
