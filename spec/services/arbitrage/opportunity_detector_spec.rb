require "rails_helper"

RSpec.describe Arbitrage::OpportunityDetector do
  subject(:detector) { described_class.new(freshness: freshness) }

  let(:freshness) { MarketData::FreshnessValidator.new(max_age: 90) }
  let(:now) { Time.current }

  def stamped(book, captured_at: now, synchronized: true)
    Arbitrage::StampedBook.new(book: book, captured_at: captured_at, synchronized?: synchronized)
  end

  describe "freshness gate" do
    it "excludes stale books from the graph" do
      fresh_book = book(market_id: "BTC-CLP", base: "BTC", quote: "CLP",
                        bids: [ [ "100", "1" ] ], asks: [ [ "101", "1" ] ])
      stale_book = book(market_id: "ETH-CLP", base: "ETH", quote: "CLP",
                        bids: [ [ "10", "1" ] ], asks: [ [ "11", "1" ] ])

      result = detector.detect([
        stamped(fresh_book),
        stamped(stale_book, captured_at: now - 200)
      ])

      expect(result.skipped_stale_markets).to eq([ stale_book ])
      expect(result.candidates).to be_present
      # Only the fresh market's spread cycle is evaluated.
      expect(result.candidates.map(&:strategy)).to eq([ "intra_market_spread" ])
    end

    it "excludes unsynchronized books" do
      unsynced = book(market_id: "BTC-CLP", base: "BTC", quote: "CLP",
                      bids: [ [ "100", "1" ] ], asks: [ [ "101", "1" ] ])

      result = detector.detect([ stamped(unsynced, synchronized: false) ])

      expect(result.candidates).to be_empty
      expect(result.skipped_stale_markets).to eq([ unsynced ])
    end
  end

  describe "cycle candidates" do
    it "evaluates cycles at the configured capital fraction" do
      detector = described_class.new(capital_fraction: d("1"), freshness: freshness)
      result = detector.detect(triangular_books.map { |b| stamped(b) })

      triangular = result.candidates.find { |candidate| candidate.strategy == "triangular" }

      expect(triangular).to be_present
      expect(triangular.initial_amount).to eq(triangular.max_executable_amount)
      expect(triangular.fingerprint).to eq("triangular:BTC>CLP>ETH")
      expect(triangular.status).to eq("profitable")
      expect(triangular.net_roi).to be > 3
      expect(triangular.cycle_payload["legs"].size).to eq(3)
      expect(triangular.cycle_payload["legs"].first["market_id"]).to eq("BTC-CLP")
    end

    it "evaluates at a fraction of the bottleneck by default" do
      detector = described_class.new(capital_fraction: d("0.1"))
      result = detector.detect(triangular_books.map { |b| stamped(b) })

      triangular = result.candidates.find { |candidate| candidate.strategy == "triangular" }

      expect(triangular.initial_amount).to eq(triangular.max_executable_amount * d("0.1"))
      expect(triangular.max_executable_amount).to be > triangular.initial_amount
    end

    it "produces spread candidates for each market" do
      result = detector.detect(triangular_books.map { |b| stamped(b) })

      spreads = result.candidates.select { |candidate| candidate.strategy == "intra_market_spread" }

      expect(spreads.size).to eq(3)
      expect(spreads.map(&:status)).to all(eq("unprofitable"))
    end
  end

  describe "cross-market candidates" do
    it "compares direct vs indirect routes" do
      result = detector.detect(triangular_books.map { |b| stamped(b) })

      cross = result.candidates.select { |candidate| candidate.strategy == "cross_market" }
      clp_btc = cross.find { |candidate| candidate.fingerprint == "cross_market:CLP>ETH>BTC" }

      expect(clp_btc).to be_present
      expect(clp_btc.status).to eq("profitable")
      expect(clp_btc.cycle_payload["direct_market_id"]).to eq("BTC-CLP")
      expect(clp_btc.cycle_payload["indirect_market_ids"]).to eq(%w[ETH-CLP ETH-BTC])
      expect(BigDecimal(clp_btc.cycle_payload["advantage_percentage"])).to be > 3
    end
  end
end
