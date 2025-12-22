## Private Chatroom

This experimental Rails 8 app began life as an implementation of the
board game ["Anagrams"](https://en.wikipedia.org/wiki/Anagrams_(game)),
but it is now focused on building minimalist, persistent chatrooms.
The intent is still to explore modern Rails-friendly JavaScript
techniques such as:

* [WebSockets](https://developer.mozilla.org/en-US/docs/Web/API/WebSocket) / [ActionCable](https://guides.rubyonrails.org/action_cable_overview.html)
* ES6 [modules](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide/Modules) and [classes](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Classes)
* [Import maps](https://guides.rubyonrails.org/working_with_javascript_in_rails.html)
* [Turbo](https://github.com/hotwired/turbo-rails)

It also includes a [Nix](https://nixos.org/) shell setup for easy
development and deployment. Run `nix-shell` in this directory to start
developing!
