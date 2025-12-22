class AddClientIdentifierToNotificationSubscriptions < ActiveRecord::Migration[8.0]
  def change
    add_column :notification_subscriptions, :client_identifier, :string
    add_index :notification_subscriptions, :client_identifier
  end
end
