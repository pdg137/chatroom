require 'rails_helper'

feature 'destroy room', type: :feature, js: true do
  let!(:room) { Room.create!(log: 'AAABBBCCC') }
  let(:confirm_text) { 'Are you sure you want to delete this room?' }

  scenario 'prompts before deleting' do
    visit room_path(room, key: room.secret_key)

    dismiss_confirm(confirm_text) do
      click_button 'Destroy this room'
    end

    expect(page).to have_current_path(room_path(room), ignore_query: true)
    expect(Room.exists?(room.id)).to be(true)
  end

  scenario 'allows deletion after accepting the confirmation' do
    visit room_path(room, key: room.secret_key)

    accept_confirm(confirm_text) do
      click_button 'Destroy this room'
    end

    expect(page).to have_current_path(rooms_path, ignore_query: true)
    expect(Room.exists?(room.id)).to be(false)
  end
end
