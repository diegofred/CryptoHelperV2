class CreateMarketSnapshots < ActiveRecord::Migration[8.1]
  def change
    create_table :market_snapshots do |t|
      t.references :market, null: false, foreign_key: true
      t.decimal :best_bid, precision: 30, scale: 18
      t.decimal :best_ask, precision: 30, scale: 18
      t.decimal :last_price, precision: 30, scale: 18
      t.decimal :volume, precision: 30, scale: 18
      t.datetime :captured_at, null: false

      t.timestamps
    end
    add_index :market_snapshots, [ :market_id, :captured_at ]
    add_index :market_snapshots, :captured_at
  end
end
