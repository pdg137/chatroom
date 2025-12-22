class CreateNotificationSubscriptions < ActiveRecord::Migration[8.0]
  def change
    create_table :notification_subscriptions do |t|
      t.references :room, null: false, foreign_key: true
      t.text :endpoint, null: false
      t.text :p256dh_key, null: false
      t.text :auth_key, null: false

      t.timestamps
    end

    add_index :notification_subscriptions, :endpoint, unique: true
  end
end
