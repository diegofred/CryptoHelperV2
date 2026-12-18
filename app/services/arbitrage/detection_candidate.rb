module Arbitrage
  # Candidate opportunity produced by a detection run — pure data, ready
  # for the lifecycle to persist.
  DetectionCandidate = Data.define(
    :strategy,
    :fingerprint,
    :cycle_payload,
    :initial_currency,
    :initial_amount,
    :final_amount,
    :gross_profit,
    :total_fees,
    :estimated_slippage,
    :net_profit,
    :net_roi,
    :max_executable_amount,
    :status
  )
end
