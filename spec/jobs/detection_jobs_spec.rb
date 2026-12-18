require "rails_helper"

RSpec.describe DetectArbitrageOpportunitiesJob do
  it "detects candidates from persisted snapshots and upserts them" do
    market = create(:market)
    create(:order_book_snapshot, market: market, captured_at: 5.seconds.ago)
    create(:market, market_id: "ETH-CLP", base_currency: "ETH")

    result = described_class.new.perform

    expect(result).to be_a(Arbitrage::OpportunityDetector::Result)
    expect(ArbitrageOpportunity.count).to eq(result.candidates.size)
    expect(ArbitrageOpportunity.active.count).to eq(ArbitrageOpportunity.count)
  end

  it "skips stale snapshots" do
    market = create(:market)
    create(:order_book_snapshot, market: market, captured_at: 1.hour.ago)

    result = described_class.new.perform

    expect(result.candidates).to be_empty
    expect(ArbitrageOpportunity.count).to eq(0)
  end
end

RSpec.describe ExpireOpportunitiesJob do
  it "delegates to the lifecycle" do
    lifecycle = instance_double(Arbitrage::OpportunityLifecycle)
    allow(Arbitrage::OpportunityLifecycle).to receive(:new).and_return(lifecycle)
    allow(lifecycle).to receive(:expire_stale)

    described_class.new.perform

    expect(lifecycle).to have_received(:expire_stale)
  end
end
