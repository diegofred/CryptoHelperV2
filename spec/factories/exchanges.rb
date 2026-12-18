FactoryBot.define do
  factory :exchange do
    sequence(:name) { |n| "Exchange #{n}" }
    sequence(:slug) { |n| "exchange-#{n}" }
    active { true }
  end

  factory :market do
    association :exchange, factory: :exchange
    market_id { "BTC-CLP" }
    base_currency { "BTC" }
    quote_currency { "CLP" }
    maker_fee { BigDecimal("0.4") }
    taker_fee { BigDecimal("0.8") }
    minimum_order_amount { BigDecimal("0.001") }
    active { true }
  end

  factory :market_snapshot do
    market
    best_bid { BigDecimal("879658.0") }
    best_ask { BigDecimal("876531.11") }
    last_price { BigDecimal("879789.0") }
    volume { BigDecimal("102.0") }
    captured_at { Time.current }
  end

  factory :order_book_snapshot do
    market
    bids { [ [ "821580.0", "0.25667389" ] ] }
    asks { [ [ "836677.14", "0.447349" ] ] }
    captured_at { Time.current }
    synchronized { true }
  end

  factory :current_order_book, class: "CurrentOrderBook" do
    market
    bids { [ [ "821580.0", "0.25667389" ] ] }
    asks { [ [ "836677.14", "0.447349" ] ] }
    captured_at { Time.current }
    synchronized { true }
  end

  factory :arbitrage_opportunity do
    association :exchange, factory: :exchange
    strategy { "triangular" }
    sequence(:fingerprint) { |n| "triangular:C#{n}" }
    cycle { { "nodes" => %w[BTC CLP ETH], "legs" => [] } }
    initial_currency { "BTC" }
    initial_amount { BigDecimal("1") }
    final_amount { BigDecimal("1.03") }
    gross_profit { BigDecimal("0.03") }
    total_fees { BigDecimal("0.001") }
    estimated_slippage { BigDecimal("0.0005") }
    net_profit { BigDecimal("0.029") }
    net_roi { BigDecimal("2.9") }
    max_executable_amount { BigDecimal("10") }
    status { "profitable" }
    detected_at { Time.current }
    last_seen_at { Time.current }
  end

  factory :arbitrage_simulation do
    association :arbitrage_opportunity, factory: :arbitrage_opportunity
    initial_currency { "BTC" }
    initial_amount { BigDecimal("1") }
    final_amount { BigDecimal("1.02") }
    net_profit { BigDecimal("0.02") }
    net_roi { BigDecimal("2.0") }
    execution_details { { "legs" => [], "assumptions" => {} } }
    market_data_timestamp { Time.current }
    status { "completed" }
  end
end
