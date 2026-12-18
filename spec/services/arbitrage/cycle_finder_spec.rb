require "rails_helper"

RSpec.describe Arbitrage::CycleFinder do
  subject(:finder) { described_class.new }

  describe "two-leg cycles" do
    it "emits one cycle per market (sell then buy back)" do
      cycles = finder.find_cycles(triangular_graph)

      two_leg = cycles.select { |cycle| cycle.nodes.size == 2 }
      expect(two_leg.size).to eq(3)
      expect(two_leg.map { |c| c.steps.map(&:market_id).uniq.size }).to all(eq(1))
    end
  end

  describe "three-leg cycles" do
    it "finds both traversal directions of the triangular cycle" do
      cycles = finder.find_cycles(triangular_graph).select { |cycle| cycle.nodes.size == 3 }

      node_orders = cycles.map(&:nodes)
      expect(node_orders).to contain_exactly(%w[BTC CLP ETH], %w[BTC ETH CLP])
    end

    it "uses three distinct markets per cycle" do
      cycles = finder.find_cycles(triangular_graph).select { |cycle| cycle.nodes.size == 3 }

      cycles.each do |cycle|
        expect(cycle.steps.map(&:market_id).uniq.size).to eq(3)
      end
    end

    it "does not emit rotations of the same cycle" do
      cycles = finder.find_cycles(triangular_graph).select { |cycle| cycle.nodes.size == 3 }

      canonical_forms = cycles.map { |cycle| cycle.nodes.rotate(cycle.nodes.index(cycle.nodes.min)) }
      expect(canonical_forms.uniq.size).to eq(cycles.size)
    end

    it "respects the configured maximum cycle length" do
      finder = described_class.new(max_length: 2)

      expect(finder.find_cycles(triangular_graph)).to all(have_attributes(nodes: have_attributes(size: 2)))
    end
  end
end
