require "rails_helper"
require "rake"

RSpec.describe "dev:seed rake task" do
  let(:task) { Rake::Task["dev:seed"] }

  before do
    Rails.application.load_tasks unless Rake::Task.task_defined?("dev:seed")
  end

  def run
    task.reenable
    task.invoke
  end

  it "is guarded to development (and test) environments" do
    allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new("production"))

    expect { run }.to raise_error(SystemExit)
  end

  it "seeds the Buda exchange with deterministic markets" do
    expect { run }.to change(Market, :count).to(5)

    buda = Exchange.find_by!(slug: "buda")
    expect(buda.markets.order(:market_id).pluck(:market_id)).to eq(
      %w[BTC-CLP BTC-USD ETH-BTC ETH-CLP SOL-CLP]
    )
    expect(buda.markets.pluck(:taker_fee).uniq).to eq([ d("0.8") ])
  end

  it "creates fresh market and order-book snapshots for every market" do
    expect { run }.to change(MarketSnapshot, :count).to(5)
      .and change(OrderBookSnapshot, :count).to(5)

    btc_clp = Market.find_by!(market_id: "BTC-CLP")
    snapshot = MarketSnapshot.find_by!(market: btc_clp)
    expect(snapshot.best_bid).to eq(d("105000"))
    expect(snapshot.best_ask).to eq(d("105100"))
    expect(snapshot.last_price).to eq(d("105050"))
    expect(snapshot.volume).to eq(d("12.5"))
    expect(snapshot.captured_at).to be_within(5.minutes).of(Time.current)

    book = OrderBookSnapshot.find_by!(market: btc_clp)
    expect(book.bids_levels.first).to eq([ d("105000"), d("0.5") ])
    expect(book.asks_levels.first).to eq([ d("105100"), d("0.4") ])
    expect(book).to be_synchronized
  end

  it "creates active and expired opportunities with deterministic financials" do
    expect { run }.to change(ArbitrageOpportunity, :count).to(4)

    profitable = ArbitrageOpportunity.find_by!(fingerprint: "triangular:BTC-CLP|ETH-CLP|ETH-BTC")
    expect(profitable.expired_at).to be_nil
    expect(profitable.status).to eq("profitable")
    expect(profitable.initial_amount).to eq(d("1"))
    expect(profitable.final_amount).to eq(d("1.014215"))
    expect(profitable.net_roi).to eq(d("1.4215"))
    expect(profitable.cycle["legs"].size).to eq(3)
    expect(profitable.cycle["legs"].first["market_id"]).to eq("BTC-CLP")
    expect(profitable.cycle["legs"].first["output_amount"]).to eq("104160")

    expired = ArbitrageOpportunity.find_by!(fingerprint: "triangular:SOL-CLP|BTC-CLP|SOL-BTC")
    expect(expired.expired_at).to be_present
    expect(expired.status).to eq("expired")
    expect(expired.expired_at).to be_present
  end

  it "creates completed simulations for seeded opportunities" do
    expect { run }.to change(ArbitrageSimulation, :count).to(2)

    simulations = ArbitrageSimulation.order(:id)
    expect(simulations.map(&:status)).to eq(%w[completed completed])
    expect(simulations.first.net_roi).to eq(d("0.98"))
    expect(simulations.first.execution_details["legs"].size).to eq(3)
    expect(simulations.second.execution_details["quotation_validation"]).to be_present
  end

  it "is idempotent: re-running keeps the same deterministic data" do
    run
    expect { run }.not_to change {
      [
        Exchange.count, Market.count, MarketSnapshot.count,
        OrderBookSnapshot.count, ArbitrageOpportunity.count, ArbitrageSimulation.count
      ]
    }

    expect(MarketSnapshot.find_by!(market: Market.find_by!(market_id: "BTC-CLP")).best_bid)
      .to eq(d("105000"))
  end
end
