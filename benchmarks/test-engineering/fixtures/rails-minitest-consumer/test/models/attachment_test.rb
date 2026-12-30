require "test_helper"

class AttachmentTest < ActiveSupport::TestCase
  test "active storage available" do
    assert defined?(ActiveStorage)
  end
end
