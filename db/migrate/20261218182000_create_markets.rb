class CreateMarkets < ActiveRecord::Migration[8.1]
  def change
    create_table :markets do |t|
      t.references :exchange, null: false, foreign_key: true
      t.string :market_id, null: false
      t.string :base_currency, null: false
      t.string :quote_currency, null: false
      t.decimal :maker_fee, precision: 8, scale: 4
      t.decimal :taker_fee, precision: 8, scale: 4
      t.decimal :minimum_order_amount, precision: 30, scale: 18
      t.boolean :active, null: false, default: true

      t.timestamps
    end
    add_index :markets, [ :exchange_id, :market_id ], unique: true
    add_index :markets, :base_currency
    add_index :markets, :quote_currency
    add_index :markets, :active
  end
end
