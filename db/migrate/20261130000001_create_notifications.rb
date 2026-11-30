class CreateNotifications < ActiveRecord::Migration[8.1]
  def change
    create_table :notifications do |t|
      t.references :user, null: false, foreign_key: true
      t.references :reservation, null: false, foreign_key: true
      t.string :kind, null: false
      t.string :title, null: false
      t.text :body, null: false
      t.string :code, null: false
      t.datetime :read_at
      t.datetime :scheduled_for
      t.boolean :sent, default: false, null: false

      t.timestamps
    end

    add_index :notifications, [ :user_id, :read_at ]
    add_index :notifications, [ :kind, :sent, :scheduled_for ]
    add_index :notifications, [ :reservation_id, :kind ], unique: true
  end
end
