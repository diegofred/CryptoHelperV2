require "rails_helper"

RSpec.describe Arbitrage::GraphBuilder do
  subject(:builder) { described_class.new }

  it "creates sell and buy edges for each market" do
    graph = builder.build([ book(market_id: "BTC-CLP", base: "BTC", quote: "CLP",
                                     bids: [ [ "100", "1" ] ], asks: [ [ "101", "1" ] ]) ])

    expect(graph.nodes).to eq(%w[BTC CLP])
    sell_edge = graph.step_between("BTC", "CLP")
    buy_edge = graph.step_between("CLP", "BTC")
    expect(sell_edge.side).to eq(:sell)
    expect(sell_edge.levels).to eq([ [ d("100"), d("1") ] ])
    expect(buy_edge.side).to eq(:buy)
    expect(buy_edge.levels).to eq([ [ d("101"), d("1") ] ])
  end

  it "converts percentage fees into fee rates" do
    graph = builder.build([ book(market_id: "BTC-CLP", base: "BTC", quote: "CLP",
                                     bids: [ [ "100", "1" ] ], asks: [ [ "101", "1" ] ], taker_fee: "0.8") ])

    expect(graph.step_between("BTC", "CLP").fee_rate).to eq(d("0.008"))
  end

  it "skips markets without order book data" do
    graph = builder.build([ book(market_id: "BTC-CLP", base: "BTC", quote: "CLP",
                                     bids: [], asks: []) ])

    expect(graph.nodes).to eq([])
  end
end
