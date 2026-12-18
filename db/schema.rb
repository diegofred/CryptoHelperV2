# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_18_220000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "arbitrage_opportunities", force: :cascade do |t|
    t.bigint "exchange_id", null: false
    t.string "strategy", null: false
    t.string "fingerprint", null: false
    t.jsonb "cycle", null: false
    t.string "initial_currency", null: false
    t.decimal "initial_amount", precision: 30, scale: 18
    t.decimal "final_amount", precision: 30, scale: 18
    t.decimal "gross_profit", precision: 30, scale: 18
    t.decimal "total_fees", precision: 30, scale: 18
    t.decimal "estimated_slippage", precision: 14, scale: 10
    t.decimal "net_profit", precision: 30, scale: 18
    t.decimal "net_roi", precision: 14, scale: 6
    t.decimal "max_executable_amount", precision: 30, scale: 18
    t.string "status", default: "unprofitable", null: false
    t.datetime "detected_at", null: false
    t.datetime "last_seen_at", null: false
    t.datetime "expired_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["detected_at"], name: "index_arbitrage_opportunities_on_detected_at"
    t.index ["exchange_id", "fingerprint"], name: "index_arbitrage_opportunities_active_fingerprint", unique: true, where: "(expired_at IS NULL)"
    t.index ["exchange_id"], name: "index_arbitrage_opportunities_on_exchange_id"
    t.index ["fingerprint"], name: "index_arbitrage_opportunities_on_fingerprint"
    t.index ["last_seen_at"], name: "index_arbitrage_opportunities_on_last_seen_at"
    t.index ["status"], name: "index_arbitrage_opportunities_on_status"
  end

  create_table "arbitrage_simulations", force: :cascade do |t|
    t.bigint "arbitrage_opportunity_id", null: false
    t.string "initial_currency", null: false
    t.decimal "initial_amount", precision: 30, scale: 18, null: false
    t.decimal "final_amount", precision: 30, scale: 18
    t.decimal "net_profit", precision: 30, scale: 18
    t.decimal "net_roi", precision: 14, scale: 6
    t.jsonb "execution_details", default: {}, null: false
    t.datetime "market_data_timestamp"
    t.string "status", default: "completed", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["arbitrage_opportunity_id"], name: "index_arbitrage_simulations_on_arbitrage_opportunity_id"
    t.index ["created_at"], name: "index_arbitrage_simulations_on_created_at"
    t.index ["status"], name: "index_arbitrage_simulations_on_status"
  end

  create_table "current_order_books", force: :cascade do |t|
    t.bigint "market_id", null: false
    t.jsonb "bids", null: false
    t.jsonb "asks", null: false
    t.datetime "captured_at", null: false
    t.boolean "synchronized", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["captured_at"], name: "index_current_order_books_on_captured_at"
    t.index ["market_id"], name: "index_current_order_books_on_market_id", unique: true
  end

  create_table "exchanges", force: :cascade do |t|
    t.string "name"
    t.string "slug"
    t.boolean "active"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_exchanges_on_slug", unique: true
  end

  create_table "market_snapshots", force: :cascade do |t|
    t.bigint "market_id", null: false
    t.decimal "best_bid", precision: 30, scale: 18
    t.decimal "best_ask", precision: 30, scale: 18
    t.decimal "last_price", precision: 30, scale: 18
    t.decimal "volume", precision: 30, scale: 18
    t.datetime "captured_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["captured_at"], name: "index_market_snapshots_on_captured_at"
    t.index ["market_id", "captured_at"], name: "index_market_snapshots_on_market_id_and_captured_at"
    t.index ["market_id"], name: "index_market_snapshots_on_market_id"
  end

  create_table "markets", force: :cascade do |t|
    t.bigint "exchange_id", null: false
    t.string "market_id", null: false
    t.string "base_currency", null: false
    t.string "quote_currency", null: false
    t.decimal "maker_fee", precision: 8, scale: 4
    t.decimal "taker_fee", precision: 8, scale: 4
    t.decimal "minimum_order_amount", precision: 30, scale: 18
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_markets_on_active"
    t.index ["base_currency"], name: "index_markets_on_base_currency"
    t.index ["exchange_id", "market_id"], name: "index_markets_on_exchange_id_and_market_id", unique: true
    t.index ["exchange_id"], name: "index_markets_on_exchange_id"
    t.index ["quote_currency"], name: "index_markets_on_quote_currency"
  end

  create_table "order_book_snapshots", force: :cascade do |t|
    t.bigint "market_id", null: false
    t.jsonb "bids", null: false
    t.jsonb "asks", null: false
    t.datetime "captured_at", null: false
    t.boolean "synchronized", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["captured_at"], name: "index_order_book_snapshots_on_captured_at"
    t.index ["market_id", "captured_at"], name: "index_order_book_snapshots_on_market_id_and_captured_at"
    t.index ["market_id"], name: "index_order_book_snapshots_on_market_id"
    t.index ["synchronized"], name: "index_order_book_snapshots_on_synchronized"
  end

  create_table "solid_queue_batch_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "batch_id", null: false
    t.datetime "created_at", null: false
    t.index ["batch_id"], name: "index_solid_queue_batch_executions_on_batch_id"
    t.index ["job_id"], name: "index_solid_queue_batch_executions_on_job_id", unique: true
  end

  create_table "solid_queue_batches", force: :cascade do |t|
    t.string "active_job_batch_id"
    t.string "description"
    t.text "on_finish"
    t.text "on_success"
    t.text "on_failure"
    t.text "metadata"
    t.integer "total_jobs", default: 0, null: false
    t.integer "completed_jobs", default: 0, null: false
    t.integer "failed_jobs", default: 0, null: false
    t.datetime "enqueued_at"
    t.datetime "finished_at"
    t.datetime "failed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active_job_batch_id"], name: "index_solid_queue_batches_on_active_job_batch_id", unique: true
    t.index ["finished_at"], name: "index_solid_queue_batches_on_finished_at"
  end

  create_table "solid_queue_blocked_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.string "concurrency_key", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.index ["concurrency_key", "priority", "job_id"], name: "index_solid_queue_blocked_executions_for_release"
    t.index ["expires_at", "concurrency_key"], name: "index_solid_queue_blocked_executions_for_maintenance"
    t.index ["job_id"], name: "index_solid_queue_blocked_executions_on_job_id", unique: true
  end

  create_table "solid_queue_claimed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "process_id"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_claimed_executions_on_job_id", unique: true
    t.index ["process_id", "job_id"], name: "index_solid_queue_claimed_executions_on_process_id_and_job_id"
  end

  create_table "solid_queue_failed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.text "error"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_failed_executions_on_job_id", unique: true
  end

  create_table "solid_queue_jobs", force: :cascade do |t|
    t.string "queue_name", null: false
    t.string "class_name", null: false
    t.text "arguments"
    t.integer "priority", default: 0, null: false
    t.string "active_job_id"
    t.datetime "scheduled_at"
    t.datetime "finished_at"
    t.string "concurrency_key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "batch_id"
    t.index ["active_job_id"], name: "index_solid_queue_jobs_on_active_job_id"
    t.index ["batch_id"], name: "index_solid_queue_jobs_on_batch_id"
    t.index ["class_name"], name: "index_solid_queue_jobs_on_class_name"
    t.index ["finished_at"], name: "index_solid_queue_jobs_on_finished_at"
    t.index ["queue_name", "finished_at"], name: "index_solid_queue_jobs_for_filtering"
    t.index ["scheduled_at", "finished_at"], name: "index_solid_queue_jobs_for_alerting"
  end

  create_table "solid_queue_pauses", force: :cascade do |t|
    t.string "queue_name", null: false
    t.datetime "created_at", null: false
    t.index ["queue_name"], name: "index_solid_queue_pauses_on_queue_name", unique: true
  end

  create_table "solid_queue_processes", force: :cascade do |t|
    t.string "kind", null: false
    t.datetime "last_heartbeat_at", null: false
    t.bigint "supervisor_id"
    t.integer "pid", null: false
    t.string "hostname"
    t.text "metadata"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.index ["last_heartbeat_at"], name: "index_solid_queue_processes_on_last_heartbeat_at"
    t.index ["name", "supervisor_id"], name: "index_solid_queue_processes_on_name_and_supervisor_id", unique: true
    t.index ["supervisor_id"], name: "index_solid_queue_processes_on_supervisor_id"
  end

  create_table "solid_queue_ready_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_ready_executions_on_job_id", unique: true
    t.index ["priority", "job_id"], name: "index_solid_queue_poll_all"
    t.index ["queue_name", "priority", "job_id"], name: "index_solid_queue_poll_by_queue"
  end

  create_table "solid_queue_recurring_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "task_key", null: false
    t.datetime "run_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_recurring_executions_on_job_id", unique: true
    t.index ["task_key", "run_at"], name: "index_solid_queue_recurring_executions_on_task_key_and_run_at", unique: true
  end

  create_table "solid_queue_recurring_tasks", force: :cascade do |t|
    t.string "key", null: false
    t.string "schedule", null: false
    t.string "command", limit: 2048
    t.string "class_name"
    t.text "arguments"
    t.string "queue_name"
    t.integer "priority", default: 0
    t.boolean "static", default: true, null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_solid_queue_recurring_tasks_on_key", unique: true
    t.index ["static"], name: "index_solid_queue_recurring_tasks_on_static"
  end

  create_table "solid_queue_scheduled_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "scheduled_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_scheduled_executions_on_job_id", unique: true
    t.index ["scheduled_at", "priority", "job_id"], name: "index_solid_queue_dispatch_all"
  end

  create_table "solid_queue_semaphores", force: :cascade do |t|
    t.string "key", null: false
    t.integer "value", default: 1, null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expires_at"], name: "index_solid_queue_semaphores_on_expires_at"
    t.index ["key", "value"], name: "index_solid_queue_semaphores_on_key_and_value"
    t.index ["key"], name: "index_solid_queue_semaphores_on_key", unique: true
  end

  add_foreign_key "arbitrage_opportunities", "exchanges"
  add_foreign_key "arbitrage_simulations", "arbitrage_opportunities"
  add_foreign_key "current_order_books", "markets"
  add_foreign_key "market_snapshots", "markets"
  add_foreign_key "markets", "exchanges"
  add_foreign_key "order_book_snapshots", "markets"
  add_foreign_key "solid_queue_batch_executions", "solid_queue_batches", column: "batch_id", on_delete: :cascade
  add_foreign_key "solid_queue_batch_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_blocked_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_claimed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_failed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_ready_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_recurring_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_scheduled_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
end
