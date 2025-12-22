require 'rails_helper'

feature 'basic chat', type: :feature, js: true do
  def expect_chat_history_to_include(text)
    expect(page).to have_field('chat_output', with: /#{Regexp.escape(text)}/)
  end

  it 'allows changing nickname and sending chat messages' do
    visit new_room_path
    click_button 'Create Room'

    expect(page).to have_css('#chat_input')
    room_url = current_url

    # there should be no keys in the URL
    expect(room_url).not_to match(/key=/)
    expect(room_url).not_to match(/\?/)

    fill_in 'chat_input', with: '/nick Alice'
    click_button 'Say'
    expect_chat_history_to_include('Someone set nickname to Alice')

    fill_in 'chat_input', with: 'Hi there'
    click_button 'Say'
    expect_chat_history_to_include('Alice said: Hi there')
  end

  it 'remembers nickname across disconnections' do
    visit new_room_path
    click_button 'Create Room'

    room_url = current_url
    fill_in 'chat_input', with: '/nick Bob'
    click_button 'Say'
    expect_chat_history_to_include('Someone set nickname to Bob')

    # Simulate disconnect by refreshing the page (new websocket connection, same cookie)
    visit room_url

    fill_in 'chat_input', with: 'Hello again'
    click_button 'Say'
    expect_chat_history_to_include('Bob said: Hello again')
  end

end
