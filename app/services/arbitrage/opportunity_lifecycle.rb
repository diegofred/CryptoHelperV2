module Arbitrage
  # Owns ArbitrageOpportunity persistence (poc.md §2.5, §13):
  # - Upsert by fingerprint: while an opportunity is active (not expired),
  #   re-detections update its metrics in place — no duplicate records for
  #   repeated market updates.
  # - Expiration: opportunities not re-detected within the TTL are marked
  #   expired; the next detection of the same route creates a fresh record.
  class OpportunityLifecycle
    def upsert_candidates(candidates, detected_at: Time.current)
      candidates.map { |candidate| upsert_candidate(candidate, detected_at) }
    end

    def expire_stale(now: Time.current, ttl: nil)
      ttl ||= AppSettings.opportunity_ttl_seconds
      threshold = now - ttl

      ArbitrageOpportunity.active
                          .where(last_seen_at: ...threshold)
                          .update_all(status: "expired", expired_at: now) # rubocop:disable Rails/SkipsModelValidations
    end

    private

    def upsert_candidate(candidate, detected_at)
      exchange = Exchange.find_by!(slug: "buda")
      opportunity = ArbitrageOpportunity.active.find_by(exchange: exchange, fingerprint: candidate.fingerprint)

      if opportunity
        opportunity.update!(candidate_attributes(candidate, detected_at, first_seen: false))
      else
        opportunity = ArbitrageOpportunity.new(
          exchange: exchange,
          fingerprint: candidate.fingerprint,
          detected_at: detected_at
        )
        opportunity.update!(candidate_attributes(candidate, detected_at, first_seen: true))
      end
      opportunity
    end

    def candidate_attributes(candidate, seen_at, first_seen:)
      {
        strategy: candidate.strategy,
        cycle: candidate.cycle_payload,
        initial_currency: candidate.initial_currency,
        initial_amount: candidate.initial_amount,
        final_amount: candidate.final_amount,
        gross_profit: candidate.gross_profit,
        total_fees: candidate.total_fees,
        estimated_slippage: candidate.estimated_slippage,
        net_profit: candidate.net_profit,
        net_roi: candidate.net_roi,
        max_executable_amount: candidate.max_executable_amount,
        status: candidate.status,
        last_seen_at: seen_at
      }.tap do |attrs|
        attrs[:detected_at] = seen_at if first_seen
      end
    end
  end
end
