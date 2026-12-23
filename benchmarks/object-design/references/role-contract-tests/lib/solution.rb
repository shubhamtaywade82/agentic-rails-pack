Release = Struct.new(:version, :notes, keyword_init: true)

class SlackChannel
  attr_reader :sent

  def initialize = @sent = []

  def announce(release) = post("v#{release.version} is out")

  def post(text) = @sent << text
end

class EmailChannel
  attr_reader :delivered

  def initialize = @delivered = []

  def announce(release) = deliver(subject: "v#{release.version}", body: release.notes)

  def deliver(subject:, body:) = @delivered << { subject:, body: }
end

class WebhookChannel
  attr_reader :payloads

  def initialize = @payloads = []

  def announce(release) = @payloads << { version: release.version, notes: release.notes }
end

class Announcer
  def initialize(channels) = @channels = channels

  def announce(release) = @channels.each { |channel| channel.announce(release) }
end
