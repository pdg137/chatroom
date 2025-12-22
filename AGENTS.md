This was originally an implementation of the game "anagrams" in Ruby on
Rails. It's a personal experimental project to help me learn modern
Javascript techniques such as Websockets, ES6, Import maps, and Turbo.

But, this is now a fork with a new purpose.  We are changing this to
be a private chatroom server. The goal now is to have persistent
chatrooms with the following features:

- accessible directly with private links (e.g. phone scanning a QR code)
- chats saved to the database for some specified time
- notifications you can subscribe to

Stack: Ruby on Rails with postgres/sqlite.
Dependencies: installed via nix (no need to run "bundle exec").
Development: test-driven development using rspec/Capybara.

Philosophy:

- minimalist self-explanatory code
- get content (HTML) right before presentation (CSS)
- use small methods
- use standard technology features over custom implementations
- do not add defensive conditional code, especially when untested
- comment only unusual parts; better to make the code itself descriptive
- refactor often
- test visible behavior of site, NOT hidden HTML attributes

Structure:

User commands in app/channels/chat_channel.rb
Room logic in app/models/room.rb
Main controller logic in app/controllers/rooms_controller.rb
