class MakeRoomLogNotNull < ActiveRecord::Migration[8.0]
  def up
    execute <<~SQL
      UPDATE rooms SET log = '' WHERE log IS NULL;
    SQL
    change_column_default :rooms, :log, ''
    change_column_null :rooms, :log, false
  end

  def down
    change_column_null :rooms, :log, true
    change_column_default :rooms, :log, nil
  end
end
