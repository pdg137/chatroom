require 'rails_helper'

RSpec.describe "rooms/index", type: :view do
  before(:each) do
    assign(:rooms, [
      Room.create!(log: 'ABCD'),
      Room.create!(log: 'ABCDE')
    ])
  end

  it "renders a list of rooms" do
    render
    cell_selector = 'div>p'
  end
end
