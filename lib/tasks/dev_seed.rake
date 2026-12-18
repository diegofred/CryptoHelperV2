# Dev-only seed: deterministic demo data so every page renders with realistic
# values (openspec change redesign-frontend-linear-dark). Financial values are
# built from strings per the BigDecimal-only convention; re-running replaces
# the seeded data in place.

class DevSeed
  TAKER_FEE = "0.8" # percent per leg, matching Buda's default taker fee
  MAKER_FEE = "0.4"

  MARKETS = {
    "BTC-CLP" => { base: "BTC", quote: "CLP", bid: "105000", ask: "105100", last: "105050", volume: "12.5", bid_amount: "0.5", ask_amount: "0.4" },
    "BTC-USD" => { base: "BTC", quote: "USD", bid: "110000", ask: "110200", last: "110100", volume: "3.2", bid_amount: "0.6", ask_amount: "0.4" },
    "ETH-BTC" => { base: "ETH", quote: "BTC", bid: "0.188", ask: "0.19", last: "0.189", volume: "45.0", bid_amount: "12.0", ask_amount: "9.5" },
    "ETH-CLP" => { base: "ETH", quote: "CLP", bid: "18900", ask: "19000", last: "18950", volume: "80.0", bid_amount: "8.0", ask_amount: "6.0" },
    "SOL-CLP" => { base: "SOL", quote: "CLP", bid: "220.5", ask: "221.0", last: "220.8", volume: "500.0", bid_amount: "120.0", ask_amount: "95.0" }
  }.freeze

  OPPORTUNITIES = [
    {
      fingerprint: "triangular:BTC-CLP|ETH-CLP|ETH-BTC",
      strategy: "triangular",
      status: "profitable",
      nodes: %w[BTC CLP ETH],
      initial_currency: "BTC",
      initial_amount: "1",
      final_amount: "1.014215",
      gross_profit: "0.022394",
      total_fees: "0.008179",
      estimated_slippage: "0.0005",
      net_profit: "0.014215",
      net_roi: "1.4215",
      max_executable_amount: "10",
      detected_at: 4.minutes.ago,
      legs: [
        { "market_id" => "BTC-CLP", "side" => "sell", "from_currency" => "BTC", "to_currency" => "CLP",
          "input_amount" => "1", "output_amount" => "104160", "effective_price" => "104160",
          "fee_amount" => "840", "slippage" => "0.0005", "levels_consumed" => 1 },
        { "market_id" => "ETH-CLP", "side" => "buy", "from_currency" => "CLP", "to_currency" => "ETH",
          "input_amount" => "104160", "output_amount" => "5.438248", "effective_price" => "19150.9",
          "fee_amount" => "83.33", "slippage" => "0.0005", "levels_consumed" => 1 },
        { "market_id" => "ETH-BTC", "side" => "sell", "from_currency" => "ETH", "to_currency" => "BTC",
          "input_amount" => "5.438248", "output_amount" => "1.014215", "effective_price" => "0.186583",
          "fee_amount" => "0.008179", "slippage" => "0.0005", "levels_consumed" => 1 }
      ]
    },
    {
      fingerprint: "triangular:ETH-CLP|BTC-CLP|ETH-BTC",
      strategy: "triangular",
      status: "profitable",
      nodes: %w[ETH CLP BTC],
      initial_currency: "ETH",
      initial_amount: "5",
      final_amount: "5.045",
      gross_profit: "0.062",
      total_fees: "0.017",
      estimated_slippage: "0.0005",
      net_profit: "0.045",
      net_roi: "0.9",
      max_executable_amount: "20",
      detected_at: 3.minutes.ago
    },
    {
      fingerprint: "intra_market_spread:SOL-CLP",
      strategy: "intra_market_spread",
      status: "profitable",
      nodes: %w[SOL CLP],
      initial_currency: "SOL",
      initial_amount: "10",
      final_amount: "10.0227",
      gross_profit: "0.0227",
      total_fees: "0.0177",
      estimated_slippage: "0.0004",
      net_profit: "0.005",
      net_roi: "0.05",
      max_executable_amount: "50",
      detected_at: 2.minutes.ago
    },
    {
      fingerprint: "triangular:SOL-CLP|BTC-CLP|SOL-BTC",
      strategy: "triangular",
      status: "expired",
      nodes: %w[SOL CLP BTC],
      initial_currency: "SOL",
      initial_amount: "10",
      final_amount: "9.96",
      gross_profit: "-0.02",
      total_fees: "0.02",
      estimated_slippage: "0.0006",
      net_profit: "-0.04",
      net_roi: "-0.4",
      max_executable_amount: "30",
      detected_at: 45.minutes.ago,
      last_seen_at: 30.minutes.ago,
      expired_at: 30.minutes.ago
    }
  ].freeze

  SIMULATIONS = [
    {
      fingerprint: "triangular:BTC-CLP|ETH-CLP|ETH-BTC",
      initial_currency: "BTC",
      initial_amount: "1",
      final_amount: "1.0098",
      net_profit: "0.0098",
      net_roi: "0.98",
      status: "completed",
      legs: OPPORTUNITIES[0][:legs],
      quotation_validation: nil
    },
    {
      fingerprint: "intra_market_spread:SOL-CLP",
      initial_currency: "SOL",
      initial_amount: "10",
      final_amount: "10.018",
      net_profit: "0.018",
      net_roi: "0.18",
      status: "completed",
      legs: [],
      quotation_validation: [
        { "market_id" => "SOL-CLP", "side" => "sell", "amount" => "10",
          "simulated_output" => "2204.1", "buda_output" => "2204.03", "delta_percentage" => "0.0031" }
      ]
    }
  ].freeze

  class << self
    def call
      reset_seeded_tables
      exchange = Exchange.create!(name: "Buda", slug: "buda")
      markets = seed_markets(exchange)
      seed_snapshots(markets)
      seed_opportunities(exchange)
      seed_simulations
    end

    private

    def reset_seeded_tables
      ArbitrageSimulation.delete_all
      ArbitrageOpportunity.delete_all
      CurrentOrderBook.delete_all
      OrderBookSnapshot.delete_all
      MarketSnapshot.delete_all
      Market.delete_all
      Exchange.delete_all
    end

    def seed_markets(exchange)
      MARKETS.map do |market_id, data|
        exchange.markets.create!(
          market_id: market_id,
          base_currency: data[:base],
          quote_currency: data[:quote],
          maker_fee: BigDecimal(MAKER_FEE),
          taker_fee: BigDecimal(TAKER_FEE),
          minimum_order_amount: BigDecimal("0.001"),
          active: true
        )
      end
    end

    def seed_snapshots(markets)
      markets.each do |market|
        data = MARKETS.fetch(market.market_id)
        MarketSnapshot.create!(
          market: market,
          best_bid: BigDecimal(data[:bid]),
          best_ask: BigDecimal(data[:ask]),
          last_price: BigDecimal(data[:last]),
          volume: BigDecimal(data[:volume]),
          captured_at: Time.current
        )
        OrderBookSnapshot.create!(
          market: market,
          bids: [ [ data[:bid], data[:bid_amount] ] ],
          asks: [ [ data[:ask], data[:ask_amount] ] ],
          captured_at: Time.current,
          synchronized: true
        )
      end
    end

    def seed_opportunities(exchange)
      OPPORTUNITIES.each do |data|
        ArbitrageOpportunity.create!(
          exchange: exchange,
          strategy: data[:strategy],
          fingerprint: data[:fingerprint],
          cycle: cycle_for(data),
          initial_currency: data[:initial_currency],
          initial_amount: BigDecimal(data[:initial_amount]),
          final_amount: BigDecimal(data[:final_amount]),
          gross_profit: BigDecimal(data[:gross_profit]),
          total_fees: BigDecimal(data[:total_fees]),
          estimated_slippage: BigDecimal(data[:estimated_slippage]),
          net_profit: BigDecimal(data[:net_profit]),
          net_roi: BigDecimal(data[:net_roi]),
          max_executable_amount: BigDecimal(data[:max_executable_amount]),
          status: data[:status],
          detected_at: data[:detected_at],
          last_seen_at: data[:last_seen_at] || Time.current,
          expired_at: data[:expired_at]
        )
      end
    end

    def cycle_for(data)
      cycle = { "nodes" => data[:nodes] }
      if data[:legs]
        cycle["legs"] = data[:legs]
      else
        cycle["direct_market_id"] = "#{data[:nodes].first}-#{data[:nodes].last}"
        cycle["indirect_market_ids"] = []
        cycle["direct_rate"] = "1"
        cycle["indirect_rate"] = data[:final_amount]
        cycle["advantage_percentage"] = data[:net_roi]
      end
      cycle
    end

    def seed_simulations
      SIMULATIONS.each do |data|
        opportunity = ArbitrageOpportunity.find_by!(fingerprint: data[:fingerprint])
        ArbitrageSimulation.create!(
          arbitrage_opportunity: opportunity,
          initial_currency: data[:initial_currency],
          initial_amount: BigDecimal(data[:initial_amount]),
          final_amount: BigDecimal(data[:final_amount]),
          net_profit: BigDecimal(data[:net_profit]),
          net_roi: BigDecimal(data[:net_roi]),
          execution_details: {
            "legs" => data[:legs],
            "assumptions" => { "fee_override" => nil, "books" => { "BTC-CLP" => Time.current.iso8601 } },
            "quotation_validation" => data[:quotation_validation]
          }.compact,
          market_data_timestamp: Time.current,
          status: data[:status]
        )
      end
    end
  end
end

namespace :dev do
  desc "Seed the development database with deterministic demo data"
  task seed: :environment do
    unless Rails.env.development? || Rails.env.test?
      abort "dev:seed is restricted to development (current: #{Rails.env})"
    end

    DevSeed.call
    puts "Seeded #{Market.count} markets, #{MarketSnapshot.count} snapshots, " \
         "#{ArbitrageOpportunity.count} opportunities, #{ArbitrageSimulation.count} simulations."
  end
end
