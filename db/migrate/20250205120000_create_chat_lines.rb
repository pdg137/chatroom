class CreateChatLines < ActiveRecord::Migration[8.0]
  def change
    create_table :chat_lines do |t|
      t.references :room, null: false, foreign_key: true
      t.text :message, null: false

      t.timestamps
    end

    add_index :chat_lines, [:room_id, :created_at]
  end
end
