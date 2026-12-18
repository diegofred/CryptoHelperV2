module Arbitrage
  # Builds the currency conversion graph from market books.
  # Each market contributes two directed edges:
  #   base -> quote (sell into bids) and quote -> base (buy from asks).
  class GraphBuilder
    def build(books)
      adjacency = {}

      books.each do |book|
        add_edge(adjacency, book, side: :sell, levels: book.bids)
        add_edge(adjacency, book, side: :buy, levels: book.asks)
      end

      Graph.new(adjacency)
    end

    private

    def add_edge(adjacency, book, side:, levels:)
      return if levels.nil? || levels.empty?

      from, to =
        if side == :sell
          [ book.base_currency, book.quote_currency ]
        else
          [ book.quote_currency, book.base_currency ]
        end

      step = ConversionStep.new(
        market_id: book.market_id,
        from_currency: from,
        to_currency: to,
        side: side,
        levels: levels,
        fee_rate: book.taker_fee / 100,
        minimum_order_amount: book.minimum_order_amount,
        base_currency: book.base_currency
      )
      (adjacency[from] ||= []) << step
    end
  end
end
