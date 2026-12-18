require "rails_helper"

RSpec.describe ArbitrageOpportunity, type: :model do
  describe "validations" do
    it "requires a known strategy and status" do
      opportunity = build(:arbitrage_opportunity, strategy: "unknown")

      expect(opportunity).not_to be_valid
      expect(opportunity.errors[:strategy]).to be_present
    end

    it "accepts the spec statuses" do
      %w[profitable unprofitable expired stale_data insufficient_liquidity invalid_route].each do |status|
        expect(build(:arbitrage_opportunity, status: status)).to be_valid
      end
    end
  end

  describe "active fingerprint uniqueness" do
    it "rejects a second active opportunity with the same fingerprint" do
      opportunity = create(:arbitrage_opportunity)

      duplicate = build(:arbitrage_opportunity, exchange: opportunity.exchange,
                                                fingerprint: opportunity.fingerprint)

      expect { duplicate.save! }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "allows a new active record once the previous one is expired" do
      opportunity = create(:arbitrage_opportunity)
      opportunity.update!(status: "expired", expired_at: Time.current)

      replacement = build(:arbitrage_opportunity, exchange: opportunity.exchange,
                                                  fingerprint: opportunity.fingerprint)

      expect(replacement.save!).to be_truthy
    end
  end

  describe "#route_label" do
    it "joins the cycle nodes" do
      opportunity = build(:arbitrage_opportunity, cycle: { "nodes" => %w[BTC CLP ETH] })

      expect(opportunity.route_label).to eq("BTC → CLP → ETH")
    end
  end
end
