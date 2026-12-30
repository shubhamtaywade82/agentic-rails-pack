require "rails_helper"

RSpec.describe "Boot", type: :request do
  it "app boots" do
    expect(Rails.application).to be_present
  end
end
