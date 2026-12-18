require "rails_helper"

RSpec.describe Market, type: :model do
  describe "validations" do
    it "requires a unique market_id per exchange" do
      market = create(:market)

      duplicate = build(:market, exchange: market.exchange, market_id: market.market_id)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:market_id]).to be_present
    end

    it "allows the same market_id on different exchanges" do
      market = create(:market)
      other_exchange = create(:exchange, slug: "other")

      same_id_other_exchange = build(:market, exchange: other_exchange, market_id: market.market_id)

      expect(same_id_other_exchange).to be_valid
    end

    it "rejects negative fees or minimum amounts" do
      market = build(:market, maker_fee: BigDecimal("-1"))

      expect(market).not_to be_valid
    end
  end

  describe "scopes" do
    it "filters active markets" do
      exchange = create(:exchange)
      create(:market, exchange: exchange)
      create(:market, exchange: exchange, market_id: "ETH-CLP", base_currency: "ETH", active: false)

      expect(described_class.active.map(&:market_id)).to eq([ "BTC-CLP" ])
    end
  end
end
