class AddFocusedToNotificationSubscriptions < ActiveRecord::Migration[8.0]
  def change
    add_column :notification_subscriptions, :focused, :boolean, default: false, null: false
  end
end
