# Marks opportunities that were not re-detected within the TTL as expired
# (poc.md §2.5).
class ExpireOpportunitiesJob < ApplicationJob
  queue_as :default

  def perform
    Arbitrage::OpportunityLifecycle.new.expire_stale
  end
end
