class DashboardController < ApplicationController
  def show
    @stats = ::Dashboard::StatsBuilder.new.build
  end

  def settings
    @settings = settings_overview
    @queue_stats = queue_stats
  end

  private

  def settings_overview
    [
      [ "BUDA_API_BASE_URL", AppSettings.buda_api_base_url ],
      [ "MARKET_DATA_MAX_AGE_SECONDS", AppSettings.market_data_max_age_seconds ],
      [ "DETECTION_MAX_AGE_SECONDS", AppSettings.detection_max_age_seconds ],
      [ "DETECTION_CAPITAL_FRACTION", AppSettings.detection_capital_fraction ],
      [ "MARKET_SNAPSHOT_INTERVAL", AppSettings.market_snapshot_interval_seconds ],
      [ "ARBITRAGE_MIN_NET_ROI", AppSettings.arbitrage_min_net_roi ],
      [ "ARBITRAGE_MAX_CYCLE_LENGTH", AppSettings.arbitrage_max_cycle_length ],
      [ "DEFAULT_SIMULATION_CURRENCY", AppSettings.default_simulation_currency ],
      [ "DEFAULT_SIMULATION_CAPITAL", AppSettings.default_simulation_capital ],
      [ "MARKET_SUBSCRIPTION_ALLOWLIST", AppSettings.market_subscription_allowlist.join(", ") ],
      [ "MARKET_SUBSCRIPTION_CAP", AppSettings.market_subscription_cap ],
      [ "OPPORTUNITY_TTL_SECONDS", AppSettings.opportunity_ttl_seconds ],
      [ "SNAPSHOT_RETENTION_DAYS", AppSettings.snapshot_retention_days ]
    ]
  end

  def queue_stats
    {
      pending_jobs: SolidQueue::Job.where(finished_at: nil).count,
      failed_jobs: SolidQueue::FailedExecution.count,
      active_processes: SolidQueue::Process.count
    }
  end
end
