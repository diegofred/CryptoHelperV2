module Arbitrage
  # Runs the engine over fresh market books and produces detection
  # candidates (poc.md §2.2, §5). No persistence here — OpportunityLifecycle
  # owns that.
  #
  # Freshness gate: books that are stale or unsynchronized are excluded
  # from the graph, so no route is ever evaluated on stale data.
  #
  # Capital: each cycle is evaluated twice — a nominal pass to discover the
  # route's liquidity bottleneck, then a final pass at a configurable
  # fraction of that bottleneck (DETECTION_CAPITAL_FRACTION, default 10%),
  # which keeps the simulated execution within realistic book depth. The
  # full bottleneck is still reported as max_executable_amount.
  class OpportunityDetector
    Result = Data.define(:candidates, :evaluated_cycles, :skipped_stale_markets)

    def initialize(
      calculator: ProfitabilityCalculator.new,
      comparator: PathComparator.new,
      freshness: MarketData::FreshnessValidator.new(max_age: AppSettings.detection_max_age_seconds),
      capital_fraction: AppSettings.detection_capital_fraction
    )
      @calculator = calculator
      @comparator = comparator
      @freshness = freshness
      @capital_fraction = capital_fraction
    end

    def detect(stamped_books)
      fresh, skipped = split_fresh(stamped_books)
      return Result.new(candidates: [], evaluated_cycles: 0, skipped_stale_markets: skipped.map(&:book)) if fresh.empty?

      graph = GraphBuilder.new.build(fresh.map(&:book))
      candidates = CycleFinder.new.find_cycles(graph).filter_map { |cycle| evaluate_cycle(cycle) }
      candidates.concat(cross_market_candidates(graph))

      Result.new(
        candidates: candidates,
        evaluated_cycles: candidates.count { |candidate| candidate.strategy != "cross_market" },
        skipped_stale_markets: skipped.map(&:book)
      )
    end

    private

    def split_fresh(stamped_books)
      stamped_books.partition do |stamped|
        @freshness.call(
          captured_at: stamped.captured_at,
          synchronized: stamped.synchronized?
        ).fresh?
      end
    end

    def evaluate_cycle(cycle)
      strategy = cycle.nodes.size == 3 ? "triangular" : "intra_market_spread"
      nominal = @calculator.evaluate(cycle.steps, BigDecimal(1), strategy: strategy)
      return unless nominal.valid?

      executable = nominal.max_executable_amount
      return if executable.nil? || executable.zero?

      evaluation = @calculator.evaluate(cycle.steps, executable * @capital_fraction, strategy: strategy)
      return unless evaluation.valid?

      DetectionCandidate.new(
        strategy: strategy,
        fingerprint: "#{strategy}:#{cycle.nodes.join('>')}",
        cycle_payload: cycle_payload(cycle, evaluation),
        initial_currency: evaluation.initial_currency,
        initial_amount: evaluation.initial_amount,
        final_amount: evaluation.final_amount,
        gross_profit: evaluation.gross_profit,
        total_fees: evaluation.total_fees,
        estimated_slippage: max_leg_slippage(evaluation),
        net_profit: evaluation.net_profit,
        net_roi: evaluation.net_roi,
        max_executable_amount: executable,
        status: status_for(evaluation)
      )
    end

    def cross_market_candidates(graph)
      graph.nodes.flat_map do |from|
        graph.steps_from(from).flat_map do |direct_step|
          @comparator.compare(graph, from, direct_step.to_currency).map do |comparison|
            cross_market_candidate(comparison)
          end
        end
      end
    end

    def cross_market_candidate(comparison)
      DetectionCandidate.new(
        strategy: "cross_market",
        fingerprint: "cross_market:#{comparison.from_currency}>#{comparison.indirect_steps.first.to_currency}>#{comparison.to_currency}",
        cycle_payload: {
          "path" => [ comparison.from_currency, comparison.indirect_steps.first.to_currency, comparison.to_currency ],
          "direct_market_id" => comparison.direct_market_id,
          "indirect_market_ids" => comparison.indirect_steps.map(&:market_id),
          "direct_rate" => comparison.direct_rate.to_s,
          "indirect_rate" => comparison.indirect_rate.to_s,
          "advantage_percentage" => comparison.advantage_percentage.to_s
        },
        initial_currency: comparison.from_currency,
        initial_amount: BigDecimal(1),
        final_amount: comparison.indirect_rate,
        gross_profit: nil,
        total_fees: nil,
        estimated_slippage: nil,
        net_profit: nil,
        net_roi: nil,
        max_executable_amount: nil,
        status: comparison.advantage_percentage.positive? ? "profitable" : "unprofitable"
      )
    end

    def cycle_payload(cycle, evaluation)
      {
        "nodes" => cycle.nodes,
        "legs" => cycle.steps.zip(evaluation.leg_outcomes).map do |step, outcome|
          {
            "market_id" => step.market_id,
            "side" => step.side.to_s,
            "from_currency" => step.from_currency,
            "to_currency" => step.to_currency,
            "input_amount" => outcome.input_amount.to_s,
            "output_amount" => outcome.output_amount.to_s,
            "fee_amount" => outcome.fee_amount.to_s,
            "effective_price" => outcome.effective_price.to_s,
            "slippage" => outcome.slippage.to_s,
            "levels_consumed" => outcome.levels_consumed
          }
        end
      }
    end

    def max_leg_slippage(evaluation)
      evaluation.leg_outcomes.map(&:slippage).compact.max
    end

    def status_for(evaluation)
      if evaluation.net_roi >= AppSettings.arbitrage_min_net_roi
        "profitable"
      else
        "unprofitable"
      end
    end
  end
end
