class CreateArbitrageOpportunities < ActiveRecord::Migration[8.1]
  def change
    create_table :arbitrage_opportunities do |t|
      t.references :exchange, null: false, foreign_key: true
      t.string :strategy, null: false
      t.string :fingerprint, null: false
      t.jsonb :cycle, null: false
      t.string :initial_currency, null: false
      t.decimal :initial_amount, precision: 30, scale: 18
      t.decimal :final_amount, precision: 30, scale: 18
      t.decimal :gross_profit, precision: 30, scale: 18
      t.decimal :total_fees, precision: 30, scale: 18
      t.decimal :estimated_slippage, precision: 14, scale: 10
      t.decimal :net_profit, precision: 30, scale: 18
      t.decimal :net_roi, precision: 14, scale: 6
      t.decimal :max_executable_amount, precision: 30, scale: 18
      t.string :status, null: false, default: "unprofitable"
      t.datetime :detected_at, null: false
      t.datetime :last_seen_at, null: false
      t.datetime :expired_at

      t.timestamps
    end
    add_index :arbitrage_opportunities, [ :exchange_id, :fingerprint ],
              unique: true, where: "expired_at IS NULL",
              name: "index_arbitrage_opportunities_active_fingerprint"
    add_index :arbitrage_opportunities, :fingerprint
    add_index :arbitrage_opportunities, :status
    add_index :arbitrage_opportunities, :detected_at
    add_index :arbitrage_opportunities, :last_seen_at
  end
end
