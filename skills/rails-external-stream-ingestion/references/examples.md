# Reference example

Reference for the `rails-external-stream-ingestion` skill. Load it on demand. The operating rules, invariants, and verification steps stay in the skill's `SKILL.md`.

## Reference example

A supervised consumer whose callbacks only enqueue, whose buffer is bounded, and whose reconnect re-establishes subscriptions explicitly:

```ruby
# app/feeds/market_feed_consumer.rb
#
# The client is injected so tests can pass a fake. Callbacks never do
# business work: they validate, time-stamp, and enqueue.
class MarketFeedConsumer
  HEARTBEAT_TIMEOUT = 15 # seconds; must be shorter than the provider's idle drop
  BUFFER_BOUND = 10_000   # bounded: burst beyond this drops oldest with a metric

  def initialize(client:, buffer:, logger: Rails.logger)
    @client = client
    @buffer = buffer
    @logger = logger
    @subscriptions = []
    @last_event_at = nil
  end

  def subscribe(instrument)
    @subscriptions << instrument
    @client.subscribe(instrument)
  end

  def start
    install_callbacks
    @client.connect
    self
  end

  def stop
    @client.close            # provider gets a clean close, not a TCP drop
    @buffer.clear
  end

  def stale?(now: Process.clock_gettime(Process::CLOCK_MONOTONIC))
    @last_event_at.nil? || (now - @last_event_at) > HEARTBEAT_TIMEOUT
  end

  private

  def install_callbacks
    @client.on_tick do |payload|
      @last_event_at = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      event = normalize(payload) or next
      @buffer << event        # bounded queue; overflow policy decided here
    end
    @client.on_disconnect { ReconnectJob.perform_later(self.class.name) }
  end

  def normalize(payload)
    return nil unless payload["token"] && payload["price"]
    return nil if @buffer.seen?(payload["token"]) # provider may redeliver

    {
      "token" => payload["token"],
      "price" => BigDecimal(payload["price"]),
      "event_time" => Time.at(payload["ts"]),   # event time, not arrival time
      "received_at" => @last_event_at
    }
  end
end
```

`ReconnectJob` re-enters through `subscribe` for each saved instrument: resubscription is explicit, never assumed.
