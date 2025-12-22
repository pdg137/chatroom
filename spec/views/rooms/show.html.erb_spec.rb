require 'rails_helper'

RSpec.describe "rooms/show", type: :view do
  before do
    assign(:room, Room.create!(log: 'ABCD'))
  end

  it "renders the destroy button" do
    render
    expect(rendered).to include("Destroy this room")
  end
end
