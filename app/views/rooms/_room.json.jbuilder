json.extract! room, :id, :created_at, :updated_at, :secret_key
json.url room_url(room, key: room.secret_key, format: :json)
