class CreateOrderBookSnapshots < ActiveRecord::Migration[8.1]
  def change
    create_table :order_book_snapshots do |t|
      t.references :market, null: false, foreign_key: true
      t.jsonb :bids, null: false
      t.jsonb :asks, null: false
      t.datetime :captured_at, null: false
      t.boolean :synchronized, null: false, default: false

      t.timestamps
    end
    add_index :order_book_snapshots, [ :market_id, :captured_at ]
    add_index :order_book_snapshots, :captured_at
    add_index :order_book_snapshots, :synchronized
  end
end
