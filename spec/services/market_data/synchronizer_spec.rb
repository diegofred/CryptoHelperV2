require "rails_helper"

RSpec.describe MarketData::Synchronizer do
  it "returns active markets capped by the subscription cap" do
    exchange = create(:exchange)
    3.times { |i| create(:market, exchange: exchange, market_id: "M#{i}-CLP", base_currency: "M#{i}") }
    create(:market, exchange: exchange, market_id: "INACTIVE-CLP", base_currency: "INACTIVE", active: false)

    synchronizer = described_class.new(cap: 2)

    expect(synchronizer.markets_to_collect.map(&:market_id)).to eq(%w[M0-CLP M1-CLP])
  end

  it "restricts collection to the allowlist when configured" do
    exchange = create(:exchange)
    create(:market, exchange: exchange)
    create(:market, exchange: exchange, market_id: "ETH-CLP", base_currency: "ETH")

    allow(AppSettings).to receive(:market_subscription_allowlist).and_return([ "ETH-CLP" ])

    expect(described_class.new.markets_to_collect.map(&:market_id)).to eq([ "ETH-CLP" ])
  end
end
