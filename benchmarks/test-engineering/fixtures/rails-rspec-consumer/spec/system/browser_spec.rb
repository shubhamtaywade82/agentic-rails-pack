require "rails_helper"
require "capybara/rspec"

RSpec.describe "Browser", type: :system do
  before { driven_by :rack_test }
  it "loads homepage" do
    visit "/"
    expect(page).to have_content("ok")
  end
end
