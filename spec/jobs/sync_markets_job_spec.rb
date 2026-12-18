require "rails_helper"

RSpec.describe SyncMarketsJob do
  subject(:job) { described_class.new }

  let(:adapter) { instance_double(Exchanges::Buda::Adapter) }
  let(:market_data) do
    [
      Exchanges::MarketData.new(
        market_id: "BTC-CLP", base_currency: "BTC", quote_currency: "CLP",
        minimum_order_amount: d("0.001"), maker_fee: d("0.4"), taker_fee: d("0.8"), active: true
      ),
      Exchanges::MarketData.new(
        market_id: "ETH-CLP", base_currency: "ETH", quote_currency: "CLP",
        minimum_order_amount: d("0.01"), maker_fee: d("0.4"), taker_fee: d("0.8"), active: true
      )
    ]
  end

  before do
    allow(adapter).to receive(:fetch_markets).and_return(market_data)
  end

  it "creates the buda exchange and all markets" do
    expect { job.perform(adapter: adapter) }.to change { Market.count }.by(2)

    expect(Exchange.find_by!(slug: "buda").name).to eq("Buda.com")
    btc_clp = Market.find_by!(market_id: "BTC-CLP")
    expect(btc_clp).to have_attributes(
      base_currency: "BTC",
      quote_currency: "CLP",
      maker_fee: d("0.4"),
      taker_fee: d("0.8"),
      minimum_order_amount: d("0.001"),
      active: true
    )
  end

  it "is idempotent: a second run updates in place without duplicating" do
    job.perform(adapter: adapter)
    market_data[0] = market_data.first.with(maker_fee: d("0.2"))

    expect { job.perform(adapter: adapter) }.not_to change(Market, :count)

    expect(Market.find_by!(market_id: "BTC-CLP").maker_fee).to eq(d("0.2"))
  end

  it "deactivates markets no longer offered by the exchange" do
    exchange = create(:exchange, slug: "buda", name: "Buda.com")
    create(:market, exchange: exchange, market_id: "XPM-CLP", base_currency: "XPM", quote_currency: "CLP")

    job.perform(adapter: adapter)

    expect(Market.find_by!(market_id: "XPM-CLP")).not_to be_active
    expect(Market.find_by!(market_id: "BTC-CLP")).to be_active
  end

  it "enqueues as a Solid Queue job" do
    expect { described_class.perform_later }.to have_enqueued_job(described_class).on_queue("default")
  end
end
