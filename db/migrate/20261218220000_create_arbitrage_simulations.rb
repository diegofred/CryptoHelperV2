class CreateArbitrageSimulations < ActiveRecord::Migration[8.1]
  def change
    create_table :arbitrage_simulations do |t|
      t.references :arbitrage_opportunity, null: false, foreign_key: true
      t.string :initial_currency, null: false
      t.decimal :initial_amount, precision: 30, scale: 18, null: false
      t.decimal :final_amount, precision: 30, scale: 18
      t.decimal :net_profit, precision: 30, scale: 18
      t.decimal :net_roi, precision: 14, scale: 6
      t.jsonb :execution_details, null: false, default: {}
      t.datetime :market_data_timestamp
      t.string :status, null: false, default: "completed"

      t.timestamps
    end
    add_index :arbitrage_simulations, :created_at
    add_index :arbitrage_simulations, :status
  end
end
