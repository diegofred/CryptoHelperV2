require "rails_helper"

RSpec.describe Arbitrage::PathComparator do
  subject(:comparator) { described_class.new }

  describe "#compare" do
    it "finds the indirect route beating the direct conversion" do
      comparisons = comparator.compare(triangular_graph, "CLP", "BTC")

      expect(comparisons.size).to eq(1)
      comparison = comparisons.first
      expect(comparison.indirect_steps.map(&:market_id)).to eq(%w[ETH-CLP ETH-BTC])
      expect(comparison.direct_rate).to eq(d("1") / d("105100"))
      expect(comparison.indirect_rate).to be_within(d("1e-25")).of(d("0.188") / d("19000"))
      expect(comparison.advantage_percentage).to be_within(d("1e-22")).of(
        ((d("0.188") / d("19000")) / (d("1") / d("105100")) - d("1")) * 100
      )
      expect(comparison.advantage_percentage).to be > 3
    end

    it "returns an empty list when no direct market exists" do
      graph = Arbitrage::GraphBuilder.new.build(triangular_books + [
        book(market_id: "SOL-CLP", base: "SOL", quote: "CLP",
             bids: [ [ "1000", "10" ] ], asks: [ [ "1010", "10" ] ])
      ])

      expect(comparator.compare(graph, "SOL", "BTC")).to eq([])
    end

    it "returns an empty list when no indirect route exists" do
      graph = Arbitrage::GraphBuilder.new.build([
        book(market_id: "BTC-CLP", base: "BTC", quote: "CLP",
             bids: [ [ "100", "1" ] ], asks: [ [ "101", "1" ] ])
      ])

      expect(comparator.compare(graph, "CLP", "BTC")).to eq([])
    end
  end
end
