require "websocket-client-simple"

module Exchanges
  module Buda
    # Streams public order book channels from Buda's Nchan WebSocket API
    # and yields parsed events: {ev:, ts:, mk:, payload:}.
    # Connection lifecycle (reconnect, backoff) is owned by the caller.
    class WebsocketClient
      BASE_URL = "wss://realtime.buda.com/sub"

      def initialize(url: nil)
        @url = url
      end

      def self.channel_url(market_ids)
        channels = market_ids.map { |id| "book%40#{id.to_s.downcase.delete('-')}" }
        "#{BASE_URL}?channel=#{channels.join(',')}"
      end

      # Blocks, streaming events to the handler until the connection closes
      # or the handler returns :stop. Raises ConnectionError on connection
      # failure so the caller can reconnect.
      # Note: the gem instance_execs event blocks on its own client object,
      # so handlers must be captured bound methods/locals, never bare
      # method calls.
      def stream(market_ids, handler:, on_open: nil)
        url = @url || self.class.channel_url(market_ids)
        ws = begin
          WebSocket::Client::Simple.connect(url)
        rescue StandardError => e
          raise ConnectionError, "connection failed: #{e.message}"
        end
        opened = Queue.new
        failure = nil
        message_handler = method(:handle_message)

        ws.on(:open) do
          on_open&.call
          opened << true
        end
        ws.on(:message) do |message|
          result = message_handler.call(message, handler)
          ws.close if result == :stop
        end
        ws.on(:close) { opened << false if opened.empty? }
        ws.on(:error) do |error|
          failure = error
          opened << false if opened.empty?
        end

        raise ConnectionError, "connection failed" unless opened.pop

        read_loop(ws)
        raise ConnectionError, "websocket error: #{failure&.message || failure&.class}" if failure
      end

      class ConnectionError < StandardError; end

      private

      def read_loop(ws)
        # websocket-client-simple runs its own reader thread; callbacks
        # handle events. Park this thread until the socket closes.
        sleep(Rational(1, 10)) while ws.open?
      rescue StandardError => e
        raise ConnectionError, e.message
      end

      def handle_message(message, handler)
        data = JSON.parse(message.data)
        event = build_event(data)
        return if event.nil?

        handler.call(event)
      rescue JSON::ParserError
        Rails.logger.warn("[buda_ws] unparseable message dropped")
        nil
      end

      def build_event(data)
        ev = data["ev"]
        return nil if ev.nil?

        {
          ev: ev,
          ts: parse_ts(data["ts"]),
          mk: data["mk"],
          payload: data
        }
      end

      def parse_ts(value)
        return if value.nil?

        BigDecimal(value.to_s)
      end
    end
  end
end
