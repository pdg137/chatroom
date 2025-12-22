class AddLogToRoom < ActiveRecord::Migration[8.0]
  def change
    add_column :rooms, :log, :text
  end
end
