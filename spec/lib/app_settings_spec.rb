require "rails_helper"

RSpec.describe AppSettings do
  around do |example|
    original = ENV.to_h
    example.run
    ENV.replace(original)
  end

  it "defaults Buda API base URL" do
    expect(described_class.buda_api_base_url).to eq("https://www.buda.com/api/v2")
  end

  it "keeps API credentials optional" do
    expect(described_class.buda_api_key).to be_nil
    expect(described_class.buda_api_secret).to be_nil
  end

  it "defaults market data max age to 3 seconds" do
    expect(described_class.market_data_max_age_seconds).to eq(3)
  end

  it "reads settings from the environment" do
    ENV["MARKET_DATA_MAX_AGE_SECONDS"] = "5"
    ENV["ARBITRAGE_MIN_NET_ROI"] = "0.5"
    ENV["DEFAULT_SIMULATION_CAPITAL"] = "250000"

    expect(described_class.market_data_max_age_seconds).to eq(5)
    expect(described_class.arbitrage_min_net_roi).to eq(BigDecimal("0.5"))
    expect(described_class.default_simulation_capital).to eq(BigDecimal("250000"))
  end

  it "parses the market subscription allowlist" do
    ENV["MARKET_SUBSCRIPTION_ALLOWLIST"] = "btc-clp, eth-clp"

    expect(described_class.market_subscription_allowlist).to eq(%w[BTC-CLP ETH-CLP])
  end

  it "returns an empty allowlist when unset" do
    expect(described_class.market_subscription_allowlist).to eq([])
  end
end
