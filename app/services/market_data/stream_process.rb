module MarketData
  # Long-lived WebSocket consumer process (poc.md §4, §8).
  #
  # Flow: subscribe to the selected markets' book channels, seed each book
  # from REST on connect (deltas older than the seed are discarded), apply
  # book-sync / book-changed events to the in-memory manager, persist the
  # current state to CurrentOrderBook every few seconds and append
  # historical OrderBookSnapshots at the configured interval. On
  # disconnection the books are marked unsynchronized (detection falls
  # back to REST snapshots) and the connection is retried with backoff.
  class StreamProcess
    PERSIST_INTERVAL_SECONDS = 2
    MAX_BACKOFF_SECONDS = 30
    SEED_DELAY_SECONDS = 1

    def initialize(
      websocket_client: Exchanges::Buda::WebsocketClient.new,
      order_book_client: Exchanges::Buda::OrderBook.new,
      manager: OrderBookManager.new,
      synchronizer: Synchronizer.new,
      persist_interval: PERSIST_INTERVAL_SECONDS,
      snapshot_interval: AppSettings.market_snapshot_interval_seconds,
      seed_delay: SEED_DELAY_SECONDS,
      logger: Rails.logger
    )
      @websocket_client = websocket_client
      @order_book_client = order_book_client
      @manager = manager
      @synchronizer = synchronizer
      @persist_interval = persist_interval
      @snapshot_interval = snapshot_interval
      @seed_delay = seed_delay
      @logger = logger
      @markets = {}
      @last_snapshot_at = nil
      @backoff_attempts = 0
    end

    def run
      trap("TERM") { exit }
      trap("INT") { exit }

      @markets = @synchronizer.markets_to_collect.index_by(&:market_id)
      @logger.info("[market_data] streaming #{@markets.size} markets: #{@markets.keys.join(', ')}")
      start_persistence_thread

      loop do
        connect_and_stream
      rescue Exchanges::Buda::WebsocketClient::ConnectionError, Exchanges::Buda::ApiError => e
        handle_connection_failure(e)
      end
    end

    private

    def connect_and_stream
      @websocket_client.stream(
        @markets.keys,
        handler: method(:handle_event),
        on_open: method(:on_open)
      )
    ensure
      mark_all_unsynchronized
    end

    def on_open
      @backoff_attempts = 0
      @logger.info("[market_data] websocket connected")
      Thread.new { seed_books_from_rest }
    end

    def handle_connection_failure(error)
      @logger.warn("[market_data] connection lost: #{error.message}; retrying")
      sleep(backoff)
      @backoff_attempts += 1
    end

    def backoff
      [ 2**@backoff_attempts, MAX_BACKOFF_SECONDS ].min
    end

    def mark_all_unsynchronized
      @manager.synchronized_market_ids.each do |market_id|
        @manager.unsync!(market_id)
      end
    end

    # Seeds every book from REST so trading can start without waiting up
    # to 5 minutes for the next book-sync. Deltas older than the seed are
    # discarded by the manager via event timestamps.
    def seed_books_from_rest
      sleep(@seed_delay)
      @markets.each_key do |market_id|
        seed_market(market_id)
        sleep(MarketData::Collector::REQUEST_DELAY_SECONDS)
      end
    rescue Exchanges::Buda::ApiError => e
      @logger.warn("[market_data] REST seed failed: #{e.message}; waiting for book-sync")
    end

    def seed_market(market_id)
      book = @order_book_client.fetch_order_book(market_id)
      @manager.seed_from_rest(
        market_id,
        book.bids,
        book.asks,
        book.captured_at,
        event_ts: BigDecimal(Time.current.to_i)
      )
      @logger.info("[market_data] seeded #{market_id} from REST (#{book.bids.size} bids / #{book.asks.size} asks)")
    end

    def handle_event(event)
      case event[:ev]
      when "book-sync"
        apply_sync_event(event)
      when "book-changed"
        apply_change_event(event)
      end
    end

    def apply_sync_event(event)
      order_book = event[:payload]["order_book"]
      return if order_book.nil?

      @manager.apply_sync(
        event[:mk],
        parse_levels(order_book["bids"]),
        parse_levels(order_book["asks"]),
        event[:ts]
      )
    end

    def apply_change_event(event)
      side, price, amount_change = event[:payload]["change"]
      return if side.nil? || price.nil? || amount_change.nil?

      @manager.apply_change(
        event[:mk],
        side,
        BigDecimal(price.to_s),
        BigDecimal(amount_change.to_s),
        event[:ts]
      )
    end

    def parse_levels(levels)
      (levels || []).map { |price, amount| [ BigDecimal(price.to_s), BigDecimal(amount.to_s) ] }
    end

    def start_persistence_thread
      Thread.new do
        loop do
          sleep(@persist_interval)
          persist_current_state
          persist_historical_snapshot
        rescue StandardError => e
          @logger.error("[market_data] persistence error: #{e.class} #{e.message}")
        end
      end
    end

    def persist_current_state
      @manager.synchronized_market_ids.each do |market_id|
        book = @manager.book(market_id)
        market = @markets[market_id]
        next if market.nil? || book.nil?

        CurrentOrderBook.find_or_initialize_by(market: market).update!(
          bids: OrderBookSnapshot.dump_levels(book.bids),
          asks: OrderBookSnapshot.dump_levels(book.asks),
          captured_at: book.captured_at,
          synchronized: true
        )
      end
    end

    def persist_historical_snapshot
      return if @last_snapshot_at && Time.current - @last_snapshot_at < @snapshot_interval

      @last_snapshot_at = Time.current
      @manager.synchronized_market_ids.each do |market_id|
        book = @manager.book(market_id)
        market = @markets[market_id]
        next if market.nil? || book.nil?

        OrderBookSnapshot.create!(
          market: market,
          bids: OrderBookSnapshot.dump_levels(book.bids),
          asks: OrderBookSnapshot.dump_levels(book.asks),
          captured_at: book.captured_at,
          synchronized: true
        )
      end
    end
  end
end
