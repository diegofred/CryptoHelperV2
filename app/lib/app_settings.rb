# Central access to operational settings (poc.md §10).
# Values are read from the environment at call time so they can be
# stubbed in tests. Public market data works without API credentials;
# BUDA_API_KEY / BUDA_API_SECRET remain optional and must never be logged.
module AppSettings
  module_function

  def buda_api_base_url
    ENV.fetch("BUDA_API_BASE_URL", "https://www.buda.com/api/v2")
  end

  def buda_api_key
    ENV["BUDA_API_KEY"]
  end

  def buda_api_secret
    ENV["BUDA_API_SECRET"]
  end

  def market_data_max_age_seconds
    ENV.fetch("MARKET_DATA_MAX_AGE_SECONDS", "3").to_i
  end

  # Relaxed freshness threshold for REST-polling detection mode; the strict
  # MARKET_DATA_MAX_AGE_SECONDS gate applies to real-time (WebSocket) data.
  def detection_max_age_seconds
    ENV.fetch("DETECTION_MAX_AGE_SECONDS", "90").to_i
  end

  # An opportunity not re-detected within this window is marked expired.
  def opportunity_ttl_seconds
    ENV.fetch("OPPORTUNITY_TTL_SECONDS", "90").to_i
  end

  # Fraction of a route's liquidity bottleneck used as the evaluation
  # capital during detection (avoids consuming full book depth).
  def detection_capital_fraction
    BigDecimal(ENV.fetch("DETECTION_CAPITAL_FRACTION", "0.1"))
  end

  def market_snapshot_interval_seconds
    ENV.fetch("MARKET_SNAPSHOT_INTERVAL", "60").to_i
  end

  def arbitrage_min_net_roi
    BigDecimal(ENV.fetch("ARBITRAGE_MIN_NET_ROI", "0.0"))
  end

  def arbitrage_max_cycle_length
    ENV.fetch("ARBITRAGE_MAX_CYCLE_LENGTH", "3").to_i
  end

  def default_simulation_currency
    ENV.fetch("DEFAULT_SIMULATION_CURRENCY", "CLP")
  end

  def default_simulation_capital
    BigDecimal(ENV.fetch("DEFAULT_SIMULATION_CAPITAL", "100000"))
  end

  # Comma-separated Buda market ids (e.g. "BTC-CLP,ETH-CLP") to subscribe
  # over WebSocket. Empty means: derive from active markets, capped at
  # market_subscription_cap to respect rate limits.
  def market_subscription_allowlist
    ENV.fetch("MARKET_SUBSCRIPTION_ALLOWLIST", "")
      .split(",")
      .map { |id| id.strip.upcase }
      .reject(&:empty?)
  end

  def market_subscription_cap
    ENV.fetch("MARKET_SUBSCRIPTION_CAP", "20").to_i
  end

  def snapshot_retention_days
    ENV.fetch("SNAPSHOT_RETENTION_DAYS", "30").to_i
  end
end
