click_button "Load results"
expect(page).to have_css("[data-testid='results'] li", count: 3)
expect(page).to have_text("Results loaded")
