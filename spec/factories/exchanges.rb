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
end
