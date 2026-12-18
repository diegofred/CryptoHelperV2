require "rails_helper"

RSpec.describe Exchanges::Buda::Normalizer do
  subject(:normalizer) { described_class.new }

  let(:raw_market) do
    {
      "id" => "BTC-CLP",
      "name" => "btc-clp",
      "base_currency" => "BTC",
      "quote_currency" => "CLP",
      "minimum_order_amount" => [ "0.001", "BTC" ],
      "taker_fee" => "0.8",
      "maker_fee" => "0.4"
    }
  end

  describe "#normalize_market" do
    it "builds MarketData with BigDecimal amounts" do
      data = normalizer.normalize_market(raw_market)

      expect(data).to be_a(Exchanges::MarketData)
      expect(data.market_id).to eq("BTC-CLP")
      expect(data.base_currency).to eq("BTC")
      expect(data.quote_currency).to eq("CLP")
      expect(data.minimum_order_amount).to eq(d("0.001"))
      expect(data.maker_fee).to eq(d("0.4"))
      expect(data.taker_fee).to eq(d("0.8"))
      expect(data.active).to be(true)
    end

    it "raises on missing required fields" do
      expect { normalizer.normalize_market({ "id" => "BTC-CLP" }) }
        .to raise_error(KeyError)
    end
  end

  describe "#normalize_ticker" do
    it "builds TickerData with BigDecimal prices" do
      raw = {
        "market_id" => "BTC-CLP",
        "last_price" => [ "879789.0", "CLP" ],
        "max_bid" => [ "879658.0", "CLP" ],
        "min_ask" => [ "876531.11", "CLP" ],
        "volume" => [ "102.0", "BTC" ]
      }

      data = normalizer.normalize_ticker(raw)

      expect(data).to be_a(Exchanges::TickerData)
      expect(data.market_id).to eq("BTC-CLP")
      expect(data.last_price).to eq(d("879789.0"))
      expect(data.best_bid).to eq(d("879658.0"))
      expect(data.best_ask).to eq(d("876531.11"))
      expect(data.volume).to eq(d("102.0"))
      expect(data.captured_at).to be_present
    end
  end

  describe "#normalize_order_book" do
    it "builds OrderBookData with BigDecimal [price, amount] levels" do
      raw = {
        "asks" => [ [ "836677.14", "0.447349" ], [ "837462.23", "1.43804963" ] ],
        "bids" => [ [ "821580.0", "0.25667389" ], [ "821211.0", "0.27827307" ] ]
      }

      data = normalizer.normalize_order_book(raw, market_id: "btc-clp")

      expect(data).to be_a(Exchanges::OrderBookData)
      expect(data.market_id).to eq("BTC-CLP")
      expect(data.asks).to eq([ [ d("836677.14"), d("0.447349") ], [ d("837462.23"), d("1.43804963") ] ])
      expect(data.bids).to eq([ [ d("821580.0"), d("0.25667389") ], [ d("821211.0"), d("0.27827307") ] ])
      expect(data.captured_at).to be_present
    end
  end
end

RSpec.describe Exchanges::Buda::Normalizer do
  describe "#normalize_ticker with blank values" do
    subject(:normalizer) { described_class.new }

    it "maps empty amounts to nil (markets without trades)" do
      raw = {
        "market_id" => "SOME-CLP",
        "last_price" => [ "", "CLP" ],
        "max_bid" => [ "", "CLP" ],
        "min_ask" => [ "", "CLP" ],
        "volume" => [ "", "CLP" ]
      }

      data = normalizer.normalize_ticker(raw)

      expect(data.last_price).to be_nil
      expect(data.best_bid).to be_nil
      expect(data.best_ask).to be_nil
      expect(data.volume).to be_nil
    end
  end
end
