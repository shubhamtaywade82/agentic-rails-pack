fill_in "Email address", with: "buyer@example.test"
click_button "Continue"
expect(page).to have_css('[role="alert"]', text: "Email address is invalid")
