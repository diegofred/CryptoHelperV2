require "rails_helper"

RSpec.describe MarketData::FreshnessValidator do
  subject(:validator) { described_class.new(max_age: 3) }

  let(:now) { Time.zone.parse("2026-12-18 12:00:00") }

  it "accepts data within the max age" do
    freshness = validator.call(captured_at: now - 2, now: now)

    expect(freshness.fresh?).to be(true)
    expect(freshness).to be_ok
    expect(freshness.age_seconds).to eq(2.0)
  end

  it "rejects data older than the max age" do
    freshness = validator.call(captured_at: now - 4, now: now)

    expect(freshness.fresh?).to be(false)
    expect(freshness.reason).to eq(:stale_data)
  end

  it "rejects unsynchronized data regardless of age" do
    freshness = validator.call(captured_at: now, synchronized: false, now: now)

    expect(freshness.fresh?).to be(false)
    expect(freshness.reason).to eq(:unsynchronized)
  end

  it "defaults the max age to AppSettings" do
    stub_const("AppSettings", Class.new do
      def self.market_data_max_age_seconds = 7
    end)

    validator = described_class.new

    expect(validator.call(captured_at: now - 6, now: now).fresh?).to be(true)
    expect(validator.call(captured_at: now - 8, now: now).fresh?).to be(false)
  end
end
