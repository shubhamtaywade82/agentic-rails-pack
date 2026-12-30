# spec/system/checkout_spec.rb
# The sign_in helper, user/product factories, routes, and UI controls are host-app contracts.
require "rails_helper"

RSpec.describe "Checkout", type: :system do
  it "lets a signed-in customer place an order" do
    customer = create(:user)
    product = create(:product, name: "Notebook", price: 12.50)

    sign_in customer
    visit product_path(product)
    click_button "Add to cart"
    click_link "Checkout"

    expect(page).to have_current_path(checkout_path)
    expect(page).to have_text("Notebook")
    click_button "Place order"

    expect(page).to have_text("Order confirmed")
    expect(customer.orders.count).to eq(1)
  end
end
