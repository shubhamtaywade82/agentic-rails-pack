# The :admin trait, sign_in helper, routes, and commit-visible DB setup are host-app contracts.
require "rails_helper"

RSpec.describe "Multi-user order approval", type: :system do
  let!(:buyer) { create(:user) }
  let!(:admin) { create(:user, :admin) }
  let!(:order) { create(:order, user: buyer, status: :pending) }

  it "shows the committed approval in the buyer's separate browser session" do
    Capybara.using_session("buyer") do
      sign_in buyer
      visit order_path(order)
      expect(page).to have_text("Pending")
    end

    Capybara.using_session("admin") do
      sign_in admin
      visit admin_order_path(order)
      click_button "Approve"
      expect(page).to have_text("Approved")
    end

    Capybara.using_session("buyer") do
      visit order_path(order)
      expect(page).to have_text("Approved")
    end
  end
end
