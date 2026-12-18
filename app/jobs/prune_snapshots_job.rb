# Housekeeping: prunes historical snapshots older than the retention window.
class PruneSnapshotsJob < ApplicationJob
  queue_as :default

  def perform(retention_days: nil)
    cutoff = retention_days || AppSettings.snapshot_retention_days
    threshold = cutoff.days.ago

    [ MarketSnapshot, OrderBookSnapshot ].each do |klass|
      klass.where(captured_at: ...threshold).in_batches.delete_all
    end
  end
end
