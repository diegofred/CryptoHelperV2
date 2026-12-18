module MarketData
  # Decides which markets should have their data collected.
  # The allowlist (MARKET_SUBSCRIPTION_ALLOWLIST) restricts collection to
  # specific market ids; otherwise all active markets are collected, capped
  # at MARKET_SUBSCRIPTION_CAP to respect exchange rate limits.
  class Synchronizer
    def initialize(cap: nil)
      @cap = cap || AppSettings.market_subscription_cap
    end

    def markets_to_collect
      markets = Market.active.order(:market_id)
      allowlist = AppSettings.market_subscription_allowlist
      markets = markets.where(market_id: allowlist) if allowlist.any?
      markets.limit(@cap)
    end
  end
end
