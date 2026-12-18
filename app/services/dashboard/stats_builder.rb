module Dashboard
  # Aggregates the overview metrics (poc.md §2.6).
  Stats = Data.define(
    :markets_monitored,
    :active_opportunities,
    :best_roi_opportunity,
    :market_data_status,
    :latest_update_at,
    :recent_opportunities,
    :profitability_series
  )

  class StatsBuilder
    LIVE_MAX_AGE = 15
    REST_FALLBACK_MAX_AGE = 120
    SERIES_LIMIT = 100

    def build
      Dashboard::Stats.new(
        markets_monitored: Market.active.count,
        active_opportunities: ArbitrageOpportunity.active.count,
        best_roi_opportunity: best_roi_opportunity,
        market_data_status: market_data_status,
        latest_update_at: latest_update_at,
        recent_opportunities: recent_opportunities,
        profitability_series: profitability_series
      )
    end

    private

    def best_roi_opportunity
      ArbitrageOpportunity.active
                          .where.not(net_roi: nil)
                          .order(net_roi: :desc)
                          .first
    end

    # :live when the WebSocket process is updating current books,
    # :rest_fallback when only REST polling is fresh, :down otherwise.
    def market_data_status
      newest_current = CurrentOrderBook.maximum(:captured_at)
      return :live if newest_current && fresh?(newest_current, LIVE_MAX_AGE)

      newest_snapshot = MarketSnapshot.maximum(:captured_at)
      return :rest_fallback if newest_snapshot && fresh?(newest_snapshot, REST_FALLBACK_MAX_AGE)

      :down
    end

    def fresh?(timestamp, max_age)
      Time.current - timestamp <= max_age
    end

    def latest_update_at
      [ CurrentOrderBook.maximum(:captured_at), MarketSnapshot.maximum(:captured_at) ].compact.max
    end

    def recent_opportunities
      ArbitrageOpportunity.recently_seen.limit(5)
    end

    # Closed-cycle opportunities' net ROI over time, oldest first, for the
    # historical profitability chart.
    def profitability_series
      ArbitrageOpportunity.where.not(net_roi: nil)
                          .where.not(strategy: "cross_market")
                          .order(detected_at: :desc)
                          .limit(SERIES_LIMIT)
                          .map { |opportunity| { at: opportunity.detected_at, roi: opportunity.net_roi } }
                          .reverse
    end
  end
end
