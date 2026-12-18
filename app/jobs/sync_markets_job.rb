# Synchronizes all available Buda markets into the Exchange/Market tables.
# Idempotent: existing markets are updated in place, markets no longer
# offered by the exchange are deactivated, and re-running produces no
# duplicates (poc.md §13).
class SyncMarketsJob < ApplicationJob
  queue_as :default

  def perform(adapter: nil)
    adapter ||= Exchanges::Buda::Adapter.new
    exchange = Exchange.find_or_create_by!(slug: "buda") do |record|
      record.name = "Buda.com"
      record.active = true
    end

    market_data = adapter.fetch_markets
    sync_markets(exchange, market_data)
  end

  private

  def sync_markets(exchange, market_data)
    seen_ids = market_data.map(&:market_id)

    market_data.each do |data|
      market = exchange.markets.find_or_initialize_by(market_id: data.market_id)
      market.assign_attributes(
        base_currency: data.base_currency,
        quote_currency: data.quote_currency,
        maker_fee: data.maker_fee,
        taker_fee: data.taker_fee,
        minimum_order_amount: data.minimum_order_amount,
        active: true
      )
      market.save!
    end

    exchange.markets.where.not(market_id: seen_ids).update_all(active: false) # rubocop:disable Rails/SkipsModelValidations
  end
end
