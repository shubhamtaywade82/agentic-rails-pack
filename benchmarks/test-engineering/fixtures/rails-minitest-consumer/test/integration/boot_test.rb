require "test_helper"

class BootTest < ActionDispatch::IntegrationTest
  test "app boots" do
    assert Rails.application
  end
end
