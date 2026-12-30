require "rails_helper"

RSpec.describe "I18n", type: :request do
  it "default locale is en" do
    expect(I18n.locale).to eq(:en)
  end
end
