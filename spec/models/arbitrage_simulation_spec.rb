require "rails_helper"

RSpec.describe ArbitrageSimulation, type: :model do
  describe "validations" do
    it "requires a positive capital" do
      simulation = build(:arbitrage_simulation, initial_amount: BigDecimal("0"))

      expect(simulation).not_to be_valid
    end

    it "requires a known status" do
      simulation = build(:arbitrage_simulation, status: "unknown")

      expect(simulation).not_to be_valid
    end
  end
end
