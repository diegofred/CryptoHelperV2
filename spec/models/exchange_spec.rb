require "rails_helper"

RSpec.describe Exchange, type: :model do
  describe "validations" do
    it "requires a name and unique slug" do
      exchange = create(:exchange)

      duplicate = Exchange.new(name: exchange.name, slug: exchange.slug)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:slug]).to be_present
    end
  end

  describe "associations" do
    it "has many markets" do
      exchange = create(:exchange)
      create(:market, exchange: exchange)

      expect(exchange.markets.count).to eq(1)
    end
  end
end
