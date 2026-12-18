class CreateCurrentOrderBooks < ActiveRecord::Migration[8.1]
  def change
    create_table :current_order_books do |t|
      t.references :market, null: false, foreign_key: true, index: false
      t.jsonb :bids, null: false
      t.jsonb :asks, null: false
      t.datetime :captured_at, null: false
      t.boolean :synchronized, null: false, default: false

      t.timestamps
    end
    add_index :current_order_books, :market_id, unique: true
    add_index :current_order_books, :captured_at
  end
end
