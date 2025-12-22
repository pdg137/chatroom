require 'securerandom'

class AddSecretKeyToRooms < ActiveRecord::Migration[8.0]
  class Room < ActiveRecord::Base
    self.table_name = 'rooms'
  end

  def up
    add_column :rooms, :secret_key, :string, null: false, default: ''
    add_index :rooms, :secret_key, unique: true

    Room.reset_column_information
    say_with_time 'Assigning secret keys to existing rooms' do
      Room.find_each do |room|
        room.update_columns(secret_key: generate_unique_key)
      end
    end

    change_column_default :rooms, :secret_key, from: '', to: nil
  end

  def down
    remove_index :rooms, :secret_key
    remove_column :rooms, :secret_key
  end

  private

  def generate_unique_key
    loop do
      key = SecureRandom.hex(4)
      break key unless Room.exists?(secret_key: key)
    end
  end
end
