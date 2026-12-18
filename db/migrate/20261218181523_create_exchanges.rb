class CreateExchanges < ActiveRecord::Migration[8.1]
  def change
    create_table :exchanges do |t|
      t.string :name
      t.string :slug
      t.boolean :active

      t.timestamps
    end
    add_index :exchanges, :slug, unique: true
  end
end
