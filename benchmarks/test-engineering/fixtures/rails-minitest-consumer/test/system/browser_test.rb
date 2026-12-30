require "test_helper"

class BrowserTest < ActionDispatch::SystemTestCase
  driven_by :rack_test
  test "loads homepage" do
    visit "/"
    assert_text "ok"
  end
end
