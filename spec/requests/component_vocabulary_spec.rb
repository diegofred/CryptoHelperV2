require "rails_helper"

RSpec.describe "Component vocabulary", type: :request do
  it "renders opportunity status values as tinted badges" do
    profitable = create(:arbitrage_opportunity, status: "profitable")
    create(:arbitrage_opportunity, status: "expired", expired_at: 1.hour.ago)

    get opportunities_path

    doc = Nokogiri::HTML(response.body)
    expect(doc.css(".badge-positive").map(&:text)).to include("profitable")

    get opportunity_path(profitable)

    doc = Nokogiri::HTML(response.body)
    expect(doc.css(".badge-positive").map(&:text)).to include("profitable")

    get opportunities_path(history: true)

    doc = Nokogiri::HTML(response.body)
    expect(doc.css(".badge-negative").map(&:text)).to include("expired")
  end

  it "renders freshness values as badges on the Markets page" do
    market = create(:market)
    create(:market_snapshot, market: market, captured_at: 5.seconds.ago)

    get markets_path

    doc = Nokogiri::HTML(response.body)
    expect(doc.css(".badge-positive").map(&:text).join).to match(/ago/)
  end

  it "renders simulation status values as badges" do
    create(:arbitrage_simulation, status: "completed")

    get simulations_path

    doc = Nokogiri::HTML(response.body)
    expect(doc.css(".badge-positive").map(&:text)).to include("completed")
  end

  it "renders an empty-state panel when there are no opportunities" do
    get opportunities_path

    doc = Nokogiri::HTML(response.body)
    expect(doc.css(".empty-state")).not_to be_empty
    expect(response.body).not_to include("<table")
  end
end
