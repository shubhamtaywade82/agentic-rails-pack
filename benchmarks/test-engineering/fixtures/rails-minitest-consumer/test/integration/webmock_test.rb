require "test_helper"
require "webmock/minitest"

class WebMockTest < ActionDispatch::IntegrationTest
  test "stubs HTTP" do
    stub_request(:get, "http://example.com/").to_return(body: "hello")
    uri = URI("http://example.com/")
    response = Net::HTTP.get(uri)
    assert_equal "hello", response
  end
end
