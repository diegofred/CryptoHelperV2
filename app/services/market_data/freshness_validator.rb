module MarketData
  # Result of a freshness check.
  Freshness = Data.define(
    :fresh?,
    :age_seconds,
    :reason
  ) do
    def ok? = reason == :ok
  end

  # Guards against analyzing stale or unsynchronized market data (poc.md §4).
  # The max age is an application safety threshold, not a latency guarantee.
  class FreshnessValidator
    def initialize(max_age: nil)
      @max_age = max_age || AppSettings.market_data_max_age_seconds
    end

    def call(captured_at:, synchronized: true, now: Time.current)
      return Freshness.new(fresh?: false, age_seconds: nil, reason: :unsynchronized) unless synchronized

      age = now - captured_at
      if age > @max_age
        Freshness.new(fresh?: false, age_seconds: age, reason: :stale_data)
      else
        Freshness.new(fresh?: true, age_seconds: age, reason: :ok)
      end
    end
  end
end
