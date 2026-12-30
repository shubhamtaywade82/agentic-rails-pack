require "rails_helper"

RSpec.describe "ActiveStorage", type: :model do
  it "is defined" do
    expect(defined?(ActiveStorage)).to be_truthy
  end
end
