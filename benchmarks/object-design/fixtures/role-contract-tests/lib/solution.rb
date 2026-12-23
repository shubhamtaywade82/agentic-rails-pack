Release = Struct.new(:version, :notes, keyword_init: true)

class SlackChannel
  attr_reader :sent

  def initialize = @sent = []

  def post(text) = @sent << text
end

class EmailChannel
  attr_reader :delivered

  def initialize = @delivered = []

  def deliver(subject:, body:) = @delivered << { subject:, body: }
end

class Announcer
  def initialize(channels) = @channels = channels

  def announce(release)
    @channels.each do |channel|
      case channel
      when SlackChannel then channel.post("v#{release.version} is out")
      when EmailChannel then channel.deliver(subject: "v#{release.version}", body: release.notes)
      end
    end
  end
end
