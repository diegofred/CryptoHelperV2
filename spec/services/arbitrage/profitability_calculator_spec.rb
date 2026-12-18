require "rails_helper"

RSpec.describe Arbitrage::ProfitabilityCalculator do
  subject(:calculator) { described_class.new }

  describe "single market spread cycle (two legs, no fees)" do
    let(:cycle) do
      Arbitrage::Cycle.new(
        nodes: %w[BTC CLP],
        steps: [
          sell_step([ [ "105000", "100" ] ]),
          buy_step([ [ "105100", "100" ] ])
        ]
      )
    end

    def sell_step(levels, fee_rate: "0")
      Arbitrage::ConversionStep.new(
        market_id: "BTC-CLP", from_currency: "BTC", to_currency: "CLP", side: :sell,
        levels: levels(levels), fee_rate: d(fee_rate), minimum_order_amount: nil, base_currency: "BTC"
      )
    end

    def buy_step(levels, fee_rate: "0")
      Arbitrage::ConversionStep.new(
        market_id: "BTC-CLP", from_currency: "CLP", to_currency: "BTC", side: :buy,
        levels: levels(levels), fee_rate: d(fee_rate), minimum_order_amount: nil, base_currency: "BTC"
      )
    end

    it "reports the loss from the bid-ask spread" do
      evaluation = calculator.evaluate(cycle.steps, d("1"), strategy: "intra_market_spread")

      expect(evaluation).to be_valid
      expect(evaluation.final_amount).to eq(d("105000") / d("105100"))
      expect(evaluation.net_profit).to eq(d("105000") / d("105100") - d("1"))
      expect(evaluation.net_roi).to eq((d("105000") / d("105100") - d("1")) * 100)
    end

    it "compounds per-leg fees back into the starting currency" do
      steps = [
        sell_step([ [ "100", "10" ] ], fee_rate: "0.01"),
        buy_step([ [ "100", "10" ] ], fee_rate: "0.01")
      ]

      evaluation = calculator.evaluate(steps, d("1"), strategy: "intra_market_spread")

      # 1 BTC -> 99 CLP (1% fee) -> 0.99 BTC gross -> 0.9801 BTC (1% fee)
      expect(evaluation.net_profit).to eq(d("-0.0199"))
      expect(evaluation.total_fees).to eq(d("1") * (d("0.9801") / d("99")) + d("0.0099"))
      expect(evaluation.gross_profit).to eq(evaluation.net_profit + evaluation.total_fees)
    end
  end

  describe "triangular cycle" do
    it "computes the profitable direction exactly" do
      graph = triangular_graph
      cycle = Arbitrage::CycleFinder.new.find_cycles(graph)
                                            .find { |c| c.nodes == %w[BTC CLP ETH] }

      evaluation = calculator.evaluate(cycle.steps, d("1"), strategy: "triangular")

      expect(evaluation).to be_valid
      expect(evaluation.initial_currency).to eq("BTC")
      expect(evaluation.final_currency).to eq("BTC")
      expect(evaluation.final_amount).to be_within(d("1e-20")).of(d("105000") / d("19000") * d("0.188"))
      expect(evaluation.net_roi).to be_within(d("1e-18")).of((d("105000") * d("0.188") / d("19000") - d("1")) * 100)
      expect(evaluation.net_roi).to be > 3
    end

    it "estimates max executable capital from the liquidity bottleneck" do
      graph = triangular_graph
      cycle = Arbitrage::CycleFinder.new.find_cycles(graph)
                                            .find { |c| c.nodes == %w[BTC CLP ETH] }

      evaluation = calculator.evaluate(cycle.steps, d("1"), strategy: "triangular")

      # Bottleneck: 100 ETH available on ETH-BTC bids, convertible back to
      # 100 * 19000 / 105000 BTC through the preceding legs' rates.
      expect(evaluation.max_executable_amount).to be_within(d("1e-18")).of(d("100") * d("19000") / d("105000"))
    end
  end

  it "propagates invalid legs with their reason" do
    steps = [
      Arbitrage::ConversionStep.new(
        market_id: "BTC-CLP", from_currency: "BTC", to_currency: "CLP", side: :sell,
        levels: levels([ [ "100", "1" ] ]), fee_rate: d("0"), minimum_order_amount: nil, base_currency: "BTC"
      ),
      Arbitrage::ConversionStep.new(
        market_id: "BTC-CLP", from_currency: "CLP", to_currency: "BTC", side: :buy,
        levels: levels([ [ "100", "0.5" ] ]), fee_rate: d("0"), minimum_order_amount: nil, base_currency: "BTC"
      )
    ]

    evaluation = calculator.evaluate(steps, d("1"), strategy: "triangular")

    expect(evaluation).not_to be_valid
    expect(evaluation.invalid_reason).to eq(:insufficient_liquidity)
  end

  it "rejects empty routes" do
    evaluation = calculator.evaluate([], d("1"), strategy: "triangular")

    expect(evaluation).not_to be_valid
    expect(evaluation.invalid_reason).to eq(:invalid_route)
  end
end
