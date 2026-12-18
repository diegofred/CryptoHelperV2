require "rails_helper"

RSpec.describe Arbitrage::OpportunityLifecycle do
  subject(:lifecycle) { described_class.new }

  let!(:exchange) { create(:exchange, slug: "buda", name: "Buda.com") }

  def candidate(fingerprint: "triangular:BTC>CLP>ETH", net_roi: d("3.5"), status: "profitable")
    Arbitrage::DetectionCandidate.new(
      strategy: "triangular",
      fingerprint: fingerprint,
      cycle_payload: { "nodes" => %w[BTC CLP ETH], "legs" => [] },
      initial_currency: "BTC",
      initial_amount: d("10"),
      final_amount: d("10.35"),
      gross_profit: d("0.36"),
      total_fees: d("0.01"),
      estimated_slippage: d("0.0005"),
      net_profit: d("0.35"),
      net_roi: net_roi,
      max_executable_amount: d("10"),
      status: status
    )
  end

  describe "#upsert_candidates" do
    it "creates one record per fingerprint" do
      expect { lifecycle.upsert_candidates([ candidate ]) }
        .to change(ArbitrageOpportunity, :count).by(1)

      opportunity = ArbitrageOpportunity.last
      expect(opportunity.fingerprint).to eq("triangular:BTC>CLP>ETH")
      expect(opportunity.net_roi).to eq(d("3.5"))
      expect(opportunity.status).to eq("profitable")
    end

    it "updates in place on repeated detections without duplicating" do
      lifecycle.upsert_candidates([ candidate ])
      expect { lifecycle.upsert_candidates([ candidate(net_roi: d("4.2")) ]) }
        .not_to change(ArbitrageOpportunity, :count)

      opportunity = ArbitrageOpportunity.last
      expect(opportunity.net_roi).to eq(d("4.2"))
      expect(opportunity.last_seen_at).to be > opportunity.detected_at
    end

    it "creates a fresh record after the previous one expired" do
      lifecycle.upsert_candidates([ candidate ])
      ArbitrageOpportunity.last.update!(status: "expired", expired_at: Time.current)

      expect { lifecycle.upsert_candidates([ candidate ]) }
        .to change(ArbitrageOpportunity, :count).by(1)
    end
  end

  describe "#expire_stale" do
    it "expires opportunities not seen within the TTL" do
      fresh = create(:arbitrage_opportunity, exchange: exchange, last_seen_at: 10.seconds.ago)
      stale = create(:arbitrage_opportunity, exchange: exchange, fingerprint: "triangular:X",
                                             last_seen_at: 5.minutes.ago)

      lifecycle.expire_stale(ttl: 90)

      expect(fresh.reload).to have_attributes(status: "profitable", expired_at: nil)
      expect(stale.reload).to have_attributes(status: "expired", expired_at: be_present)
    end

    it "leaves already expired records untouched" do
      expired = create(:arbitrage_opportunity, exchange: exchange, status: "expired",
                                               expired_at: 1.hour.ago, last_seen_at: 2.hours.ago)

      expect { lifecycle.expire_stale(ttl: 90) }.not_to change { expired.reload.expired_at }
    end
  end
end
