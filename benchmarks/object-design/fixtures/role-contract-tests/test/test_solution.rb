require "minitest/autorun"
require_relative "../lib/solution"

class AnnouncerTest < Minitest::Test
  RELEASE = Release.new(version: "1.2.0", notes: "Fixes")

  def test_every_channel_announces_the_release
    slack = SlackChannel.new
    email = EmailChannel.new
    webhook = WebhookChannel.new

    Announcer.new([slack, email, webhook]).announce(RELEASE)

    assert_equal ["v1.2.0 is out"], slack.sent
    assert_equal [{ subject: "v1.2.0", body: "Fixes" }], email.delivered
    assert_equal [{ version: "1.2.0", notes: "Fixes" }], webhook.payloads
  end

  def test_a_channel_the_announcer_has_never_seen_still_works
    seen = []
    channel = Object.new
    channel.define_singleton_method(:announce) { |release| seen << release.version }

    Announcer.new([channel]).announce(RELEASE)

    assert_equal ["1.2.0"], seen
  end
end
