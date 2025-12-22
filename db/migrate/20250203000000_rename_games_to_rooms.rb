class RenameGamesToRooms < ActiveRecord::Migration[8.0]
  def up
    return if table_exists?(:rooms) || !table_exists?(:games)
    rename_table :games, :rooms
  end

  def down
    return if table_exists?(:games) || !table_exists?(:rooms)
    rename_table :rooms, :games
  end
end
