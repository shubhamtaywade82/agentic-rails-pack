require "test_helper"

class OrderMailerTest < ActionMailer::TestCase
  test "confirmation email" do
    email = OrderMailer.confirmation(1)
    assert_emails 1 do
      email.deliver_now
    end
    assert_equal ["user@example.com"], email.to
  end
end
