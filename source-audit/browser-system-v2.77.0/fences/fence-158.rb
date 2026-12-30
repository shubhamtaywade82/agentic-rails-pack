require "rails_helper"

RSpec.describe 'sign-in page', type: :system do
  it 'exposes labeled controls and a clear page structure' do
    visit new_session_path

    expect(page).to have_css('main')
    expect(page).to have_css('h1', text: 'Sign in')
    # have_field locates each input by its associated visible label.
    expect(page).to have_field('Email')
    expect(page).to have_field('Password')
    expect(page).to have_button('Sign in')
  end
end
