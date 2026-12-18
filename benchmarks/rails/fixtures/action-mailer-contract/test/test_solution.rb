# frozen_string_literal: true

require_relative "test_helper"
require_relative "../lib/solution"

class SecurityMailerTest < Minitest::Test
  def setup
    @mailer = SecurityMailer.new(
      users: {
        1 => { tenant_id: 10, email: "owner@acme.test" },
        2 => { tenant_id: 11, email: "other@test" }
      }
    )
  end

  def test_rails_application_boots
    assert_predicate Rails.application, :initialized?
    assert_includes SecurityDeliveryMailer.ancestors, ActionMailer::Base
  end

  def test_owner_is_recipient
    assert_equal "owner@acme.test", @mailer.security_notice(user_id: 1, tenant_id: 10)[:to]
  end

  def test_async_delivery_enqueues_mail_delivery_job
    delivery = @mailer.deliver_later(user_id: 1, tenant_id: 10)

    assert_equal "ActionMailer::MailDeliveryJob", delivery[:job]
    assert_enqueued_jobs 1, only: ActionMailer::MailDeliveryJob

    perform_enqueued_jobs
    assert_equal 1, ActionMailer::Base.deliveries.size
    assert_equal ["owner@acme.test"], ActionMailer::Base.deliveries.last.to
  end

  def test_cross_tenant_is_rejected
    assert_nil @mailer.deliver_later(user_id: 2, tenant_id: 10)
    assert_no_enqueued_jobs
  end
end
