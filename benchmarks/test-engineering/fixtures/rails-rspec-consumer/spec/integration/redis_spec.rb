require "rails_helper"
require "redis"

RSpec.describe "Redis", type: :request do
  it "connects and sets/gets" do
    r = Redis.new
    r.set("k", "v")
    expect(r.get("k")).to eq("v")
    r.del("k")
  end
end
