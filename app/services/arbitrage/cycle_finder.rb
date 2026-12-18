module Arbitrage
  # Enumerates closed conversion cycles from the graph.
  #
  # Dedup rules (poc.md §5):
  # - Rotations of the same cycle are emitted once: cycles are only
  #   started from their lexicographically smallest currency, and
  #   intermediate nodes must sort after it.
  # - Two-leg cycles (A -> B -> A on a single market) are reversal-symmetric
  #   (buy then sell vs sell then buy is the same trade set), so each market
  #   yields exactly one two-leg cycle.
  # - Three-leg cycles in opposite traversal directions use different order
  #   book sides and are kept as distinct opportunities.
  class CycleFinder
    def initialize(max_length: nil)
      @max_length = max_length || AppSettings.arbitrage_max_cycle_length
    end

    def find_cycles(graph)
      cycles = []
      cycles.concat(two_leg_cycles(graph)) if @max_length >= 2
      cycles.concat(three_leg_cycles(graph)) if @max_length >= 3
      cycles
    end

    private

    def two_leg_cycles(graph)
      graph.nodes.flat_map do |base|
        graph.steps_from(base).filter_map do |sell_step|
          next unless sell_step.side == :sell

          buy_back = graph.steps_from(sell_step.to_currency).find do |step|
            step.side == :buy && step.market_id == sell_step.market_id
          end
          next unless buy_back

          Cycle.new(nodes: [ base, sell_step.to_currency ], steps: [ sell_step, buy_back ])
        end
      end
    end

    def three_leg_cycles(graph)
      cycles = []

      graph.nodes.each do |start|
        graph.steps_from(start).each do |first|
          next unless first.to_currency > start

          graph.steps_from(first.to_currency).each do |second|
            next unless second.to_currency > start
            next if second.to_currency == first.to_currency
            next if second.market_id == first.market_id

            closing = graph.steps_from(second.to_currency).find do |third|
              third.to_currency == start &&
                third.market_id != first.market_id &&
                third.market_id != second.market_id
            end
            next unless closing

            cycles << Cycle.new(
              nodes: [ start, first.to_currency, second.to_currency ],
              steps: [ first, second, closing ]
            )
          end
        end
      end

      cycles
    end
  end
end
