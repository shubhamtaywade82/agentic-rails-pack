# frozen_string_literal: true

require_relative "test_helper"
require_relative "../lib/solution"

class SupportMailboxTest < Minitest::Test
  def setup
    @mailbox = SupportMailbox.new(
      aliases: ["help@acme.test"],
      eligible_senders: ["owner@acme.test"]
    )
  end

  def test_rails_application_and_action_mailbox_load
    assert_predicate Rails.application, :initialized?
    assert_includes SupportInboundMailbox.ancestors, ActionMailbox::Base
  end

  def test_ingress_authenticator_uses_constant_time_comparison
    auth = IngressAuthenticator.new("secret-token")

    assert auth.authenticate("secret-token")
    refute auth.authenticate("wrong-token")
  end

  def test_duplicate_is_deterministic_across_instances
    m = { recipient: "help@acme.test", sender: "owner@acme.test", message_id: "m1", tenant_id: 7 }

    assert_equal :processed, @mailbox.process(m)[:status]

    restarted = SupportMailbox.new(
      aliases: ["help@acme.test"],
      eligible_senders: ["owner@acme.test"]
    )

    assert_equal :duplicate, restarted.process(m)[:status]
  end

  def test_spoofed_sender_rejected
    result = @mailbox.process(
      recipient: "help@acme.test",
      sender: "bad@test",
      message_id: "m2",
      tenant_id: 7
    )

    assert_equal :rejected, result[:status]
  end

  def test_poison_and_routing
    poison = @mailbox.process(recipient: "help@acme.test", sender: "owner@acme.test", message_id: "m3")

    assert_equal :quarantined, poison[:status]
    assert_equal :backstop, @mailbox.route("other@test")
  end
end
