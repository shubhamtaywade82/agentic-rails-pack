require "rails_helper"
require "webmock/rspec"

RSpec.describe "WebMock", type: :request do
  it "stubs HTTP" do
    stub_request(:get, "http://example.com/").to_return(body: "hello")
    uri = URI("http://example.com/")
    response = Net::HTTP.get(uri)
    expect(response).to eq("hello")
  end
end
