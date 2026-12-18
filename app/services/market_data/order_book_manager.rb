module MarketData
  # In-memory working order books for the market_data process (poc.md §4).
  #
  # State per market:
  # - bids/asks as { price => amount } hashes; sorted levels are produced
  #   on read (bids descending, asks ascending).
  # - last_event_ts per market: highest event timestamp applied, used to
  #   discard out-of-order or already-reflected deltas after a REST seed.
  # - synchronized?: false until the first full book-sync (or a REST seed).
  #   Unsynchronized books are never served for analysis.
  class OrderBookManager
    Book = Data.define(:market_id, :bids, :asks, :synchronized?, :captured_at)

    def initialize
      @books = {}
      @last_event_ts = {}
    end

    def track(market_id)
      @books[market_id] ||= Book.new(
        market_id: market_id, bids: {}, asks: {}, synchronized?: false, captured_at: nil
      )
    end

    def apply_sync(market_id, bids, asks, event_ts, captured_at: Time.current)
      return if stale_event?(market_id, event_ts)

      @books[market_id] = track(market_id).with(
        bids: levels_to_hash(bids),
        asks: levels_to_hash(asks),
        synchronized?: true,
        captured_at: captured_at
      )
      @last_event_ts[market_id] = event_ts if event_ts
    end

    def apply_change(market_id, side, price, amount_change, event_ts, captured_at: Time.current)
      return if stale_event?(market_id, event_ts)

      book = track(market_id)
      return unless book.synchronized?

      levels = (side == "bids") ? book.bids : book.asks
      new_amount = (levels[price] || BigDecimal(0)) + amount_change
      if new_amount.positive?
        levels[price] = new_amount
      else
        levels.delete(price)
      end

      @books[market_id] = book.with(captured_at: captured_at)
      @last_event_ts[market_id] = event_ts if event_ts
    end

    # REST seed: replaces the book and marks it synchronized. Deltas with
    # event_ts older than the seed are discarded afterwards.
    def seed_from_rest(market_id, bids, asks, captured_at, event_ts: nil)
      @books[market_id] = track(market_id).with(
        bids: levels_to_hash(bids),
        asks: levels_to_hash(asks),
        synchronized?: true,
        captured_at: captured_at
      )
      @last_event_ts[market_id] = event_ts if event_ts
    end

    def book(market_id)
      book = @books[market_id]
      return unless book&.synchronized?

      Book.new(
        market_id: market_id,
        bids: sorted_levels(book.bids, descending: true),
        asks: sorted_levels(book.asks, descending: false),
        synchronized?: true,
        captured_at: book.captured_at
      )
    end

    def synchronized?(market_id)
      @books[market_id]&.synchronized? == true
    end

    # Marks a book unsynchronized (e.g. after a disconnection) so it is
    # never served for analysis until the next sync or REST seed.
    def unsync!(market_id)
      book = @books[market_id]
      return unless book

      @books[market_id] = book.with(synchronized?: false)
    end

    def synchronized_market_ids
      @books.select { |_, book| book.synchronized? }.keys
    end

    def unsynchronized_market_ids
      @books.reject { |_, book| book.synchronized? }.keys
    end

    private

    def stale_event?(market_id, event_ts)
      return false if event_ts.nil?

      (last = @last_event_ts[market_id]) && event_ts < last
    end

    def levels_to_hash(levels)
      levels.each_with_object({}) do |(price, amount), hash|
        hash[price] = amount
      end
    end

    def sorted_levels(levels, descending:)
      levels.map { |price, amount| [ price, amount ] }
            .sort_by { |(price, _)| price }
            .then { |sorted| descending ? sorted.reverse : sorted }
    end
  end
end
