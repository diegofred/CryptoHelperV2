require "rails_helper"

RSpec.describe Exchanges::Buda::WebsocketClient do
  describe ".channel_url" do
    it "builds the Nchan subscription URL for multiple markets" do
      url = described_class.channel_url(%w[BTC-CLP ETH-CLP])

      expect(url).to eq("wss://realtime.buda.com/sub?channel=book%40btcclp,book%40ethclp")
    end
  end

  describe "#stream event dispatch" do
    subject(:client) { described_class.new }

    let(:fake_socket) do
      Class.new do
        attr_reader :closed

        def initialize
          @handlers = {}
          @closed = false
        end

        def on(event, &block)
          @handlers[event] = block
        end

        def trigger(event, payload = nil)
          @handlers.fetch(event).call(payload)
        end

        def open? = !@closed

        def close
          @closed = true
        end
      end.new
    end

    before do
      allow(WebSocket::Client::Simple).to receive(:connect).and_return(fake_socket)
    end

    def stream_in_thread
      events = []
      thread = Thread.new do
        client.stream(%w[BTC-CLP], handler: ->(event) { events << event })
      rescue Exchanges::Buda::WebsocketClient::ConnectionError
        nil
      end
      sleep(0.1) # let the stream register its handlers
      [ events, thread ]
    end

    it "parses book-changed events" do
      events, thread = stream_in_thread
      fake_socket.trigger(:open)
      sleep(0.05)
      fake_socket.trigger(:message, Struct.new(:data).new(
        '{"ev":"book-changed","ts":"1700000000.123","mk":"BTC-CLP","change":["bids","100","0.5"]}'
      ))
      sleep(0.05)

      expect(events.first).to include(ev: "book-changed", mk: "BTC-CLP")
      expect(events.first[:ts]).to eq(BigDecimal("1700000000.123"))
      expect(events.first[:payload]["change"]).to eq(%w[bids 100 0.5])
      fake_socket.close
      thread.join(1)
    end

    it "parses book-sync events" do
      events, thread = stream_in_thread
      fake_socket.trigger(:open)
      sleep(0.05)
      fake_socket.trigger(:message, Struct.new(:data).new(
        '{"ev":"book-sync","ts":"1700000000.5","mk":"BTC-CLP","order_book":{"bids":[["100","1"]],"asks":[["101","1"]]}}'
      ))
      sleep(0.05)

      expect(events.first[:ev]).to eq("book-sync")
      expect(events.first[:payload]["order_book"]["bids"]).to eq([ [ "100", "1" ] ])
      fake_socket.close
      thread.join(1)
    end

    it "drops unparseable messages without crashing" do
      events, thread = stream_in_thread
      fake_socket.trigger(:open)
      sleep(0.05)
      expect { fake_socket.trigger(:message, Struct.new(:data).new("<html>")) }
        .not_to raise_error
      expect(events).to be_empty
      fake_socket.close
      thread.join(1)
    end

    it "raises ConnectionError when the connection fails" do
      allow(WebSocket::Client::Simple).to receive(:connect).and_raise(StandardError, "boom")

      expect { client.stream(%w[BTC-CLP], handler: ->(_) { }) }
        .to raise_error(Exchanges::Buda::WebsocketClient::ConnectionError)
    end
  end
end
