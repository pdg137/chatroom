class RemoveLogFromRooms < ActiveRecord::Migration[8.0]
  def change
    remove_column :rooms, :log, :text
  end
end
