require "test_helper"
require "redis"

class RedisTest < ActionDispatch::IntegrationTest
  test "connects and sets/gets" do
    r = Redis.new
    r.set("k", "v")
    assert_equal "v", r.get("k")
    r.del("k")
  end
end
