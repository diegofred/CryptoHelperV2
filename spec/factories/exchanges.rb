FactoryBot.define do
  factory :exchange do
    name { "Buda.com" }
    slug { "buda" }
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
end
