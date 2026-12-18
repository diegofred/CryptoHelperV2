module Simulations
  # Re-evaluates an opportunity's conversion route against the freshest
  # available order books with a user-supplied capital (poc.md §2.4).
  # The market data timestamp retained on the simulation is the oldest
  # book captured_at used, so results are always traceable to data.
  class Runner
    Result = Data.define(:evaluation, :books_used, :market_data_timestamp)

    def initialize(calculator: Arbitrage::ProfitabilityCalculator.new)
      @calculator = calculator
    end

    def run(opportunity:, capital:, fee_override: nil)
      market_ids = route_market_ids(opportunity)
      if market_ids.empty?
        return Result.new(
          evaluation: Arbitrage::RouteEvaluation.invalid(
            strategy: opportunity.strategy, steps: [], reason: :missing_market_data
          ),
          books_used: {},
          market_data_timestamp: nil
        )
      end

      books = fetch_books(market_ids)
      missing = market_ids - books.keys
      if missing.any?
        return Result.new(
          evaluation: Arbitrage::RouteEvaluation.invalid(
            strategy: opportunity.strategy, steps: [], reason: :missing_market_data
          ),
          books_used: {},
          market_data_timestamp: nil
        )
      end

      steps = build_steps(opportunity, books, fee_override)
      evaluation = @calculator.evaluate(steps, capital, strategy: opportunity.strategy)
      Result.new(
        evaluation: evaluation,
        books_used: books,
        market_data_timestamp: books.values.map(&:captured_at).min
      )
    end

    private

    def route_market_ids(opportunity)
      cycle = opportunity.cycle
      if cycle["legs"].present?
        cycle["legs"].map { |leg| leg["market_id"] }
      else
        cycle["indirect_market_ids"] || []
      end
    end

    def fetch_books(market_ids)
      market_ids.filter_map do |market_id|
        market = Market.find_by(market_id: market_id)
        next if market.nil?

        book = freshest_book(market)
        [ market_id, book ] if book
      end.to_h
    end

    def freshest_book(market)
      current = CurrentOrderBook.find_by(market: market)
      snapshot = OrderBookSnapshot.latest_for(market)
      [ current, snapshot ].compact.max_by(&:captured_at)
    end

    def build_steps(opportunity, books, fee_override)
      cycle = opportunity.cycle
      if cycle["legs"].present?
        cycle["legs"].map { |leg| step_from_leg(leg, books, fee_override) }
      else
        steps_from_path(cycle, books, fee_override)
      end
    end

    def step_from_leg(leg, books, fee_override)
      book = books.fetch(leg["market_id"])
      market = book.market
      side = leg["side"].to_sym

      Arbitrage::ConversionStep.new(
        market_id: leg["market_id"],
        from_currency: leg["from_currency"],
        to_currency: leg["to_currency"],
        side: side,
        levels: side == :sell ? book.bids_levels : book.asks_levels,
        fee_rate: fee_rate(market, fee_override),
        minimum_order_amount: market.minimum_order_amount,
        base_currency: market.base_currency
      )
    end

    # Cross-market opportunities store an open path [from, mid, to] plus
    # the indirect market ids; each pair is matched to its market and the
    # side is derived from the market's base/quote orientation.
    def steps_from_path(cycle, books, fee_override)
      path = cycle["path"]
      market_ids = cycle["indirect_market_ids"]

      path.each_cons(2).zip(market_ids).map do |(from_currency, to_currency), market_id|
        book = books.fetch(market_id)
        market = book.market
        side = market.base_currency == from_currency ? :sell : :buy

        Arbitrage::ConversionStep.new(
          market_id: market_id,
          from_currency: from_currency,
          to_currency: to_currency,
          side: side,
          levels: side == :sell ? book.bids_levels : book.asks_levels,
          fee_rate: fee_rate(market, fee_override),
          minimum_order_amount: market.minimum_order_amount,
          base_currency: market.base_currency
        )
      end
    end

    def fee_rate(market, fee_override)
      rate = fee_override.present? ? BigDecimal(fee_override.to_s) : market.taker_fee
      rate / 100
    end
  end
end
