require "rails_helper"

RSpec.describe Exchanges::Buda::Quotations do
  subject(:quotations) { described_class.new(client: client) }

  let(:client) { instance_double(Exchanges::Buda::Client) }

  describe "#fetch for a sell leg" do
    it "normalizes ask_given_size quotations" do
      allow(client).to receive(:post).with(
        "markets/btc-clp/quotations",
        { type: "ask_given_size", amount: "0.5" }
      ).and_return(
        "quotation" => {
          "amount" => [ "0.5", "BTC" ],
          "base_exchanged" => [ "0.5", "BTC" ],
          "fee" => [ "3.95", "CLP" ],
          "incomplete" => false,
          "quote_balance_change" => [ "49385.5", "CLP" ],
          "quote_exchanged" => [ "49389.45", "CLP" ],
          "type" => "ask_given_size"
        }
      )

      quotation = quotations.fetch("BTC-CLP", "ask_given_size", d("0.5"))

      expect(quotation.gross_exchanged).to eq(d("49389.45"))
      expect(quotation.fee).to eq(d("3.95"))
      expect(quotation.net_received).to eq(d("49385.5"))
      expect(quotation).not_to be_incomplete
    end
  end

  describe "#fetch for a buy leg" do
    it "normalizes bid_given_value quotations with net base received" do
      allow(client).to receive(:post).with(
        "markets/eth-btc/quotations",
        { type: "bid_given_value", amount: "1000.0" }
      ).and_return(
        "quotation" => {
          "amount" => [ "1000", "BTC" ],
          "base_balance_change" => [ "0.0992", "BTC" ],
          "base_exchanged" => [ "0.1", "BTC" ],
          "fee" => [ "0.0008", "BTC" ],
          "incomplete" => false,
          "quote_exchanged" => [ "1000", "BTC" ],
          "type" => "bid_given_value"
        }
      )

      quotation = quotations.fetch("ETH-BTC", "bid_given_value", d("1000"))

      expect(quotation.gross_exchanged).to eq(d("0.1"))
      expect(quotation.net_received).to eq(d("0.0992"))
    end
  end
end
