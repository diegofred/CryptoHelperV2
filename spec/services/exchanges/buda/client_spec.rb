require "rails_helper"

RSpec.describe Exchanges::Buda::Client do
  subject(:client) { described_class.new(base_url: "https://www.buda.com/api/v2") }

  describe "#get" do
    it "returns parsed JSON on success" do
      stub_request(:get, "https://www.buda.com/api/v2/markets")
        .to_return(status: 200, body: '{"markets": []}', headers: { "Content-Type" => "application/json" })

      expect(client.get("markets")).to eq("markets" => [])
    end

    it "raises NotFoundError on 404" do
      stub_request(:get, "https://www.buda.com/api/v2/markets/nope/ticker").to_return(status: 404)

      expect { client.get("markets/nope/ticker") }.to raise_error(Exchanges::Buda::NotFoundError)
    end

    it "raises ApiError on server error" do
      stub_request(:get, "https://www.buda.com/api/v2/markets").to_return(status: 500)

      expect { client.get("markets") }.to raise_error(Exchanges::Buda::ApiError, /500/)
    end

    it "raises ApiError on invalid JSON" do
      stub_request(:get, "https://www.buda.com/api/v2/markets").to_return(status: 200, body: "<html>")

      expect { client.get("markets") }.to raise_error(Exchanges::Buda::ApiError, /invalid JSON/)
    end

    it "raises ApiError on connection timeout" do
      stub_request(:get, "https://www.buda.com/api/v2/markets").to_timeout

      expect { client.get("markets") }.to raise_error(Exchanges::Buda::ApiError, /connection failure/)
    end

    it "raises ApiError when connection is refused" do
      stub_request(:get, "https://www.buda.com/api/v2/markets").to_raise(Errno::ECONNREFUSED)

      expect { client.get("markets") }.to raise_error(Exchanges::Buda::ApiError, /connection failure/)
    end
  end
end
