# Deterministic BigDecimal construction for financial specs.
# Always build amounts from strings: d("0.1"), never d(0.1).
module BigDecimalHelpers
  def d(value)
    BigDecimal(value.to_s)
  end
end

RSpec.configure { |config| config.include BigDecimalHelpers }
