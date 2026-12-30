require "rails_helper"
require "capybara/rspec"

RSpec.describe "Handbook fences 73 and 74", type: :system do
  before { driven_by :rack_test }

  it "loads results" do
    visit results_path
    click_button "Load results"
    expect(page).to have_css("[data-testid='results'] li", count: 3)
    expect(page).to have_text("Results loaded")
  end

  it "shows an invalid email alert" do
    visit new_signup_path
    fill_in "Email address", with: ""
    click_button "Continue"
    expect(page).to have_css('[role="alert"]', text: "Email address is invalid")
  end
end