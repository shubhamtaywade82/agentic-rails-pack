# Reference example

Reference for the `rails-api-integration` skill. Load it on demand. The operating rules, invariants, and verification steps stay in the skill's `SKILL.md`.

## Reference example

An external client whose timeout is explicit, whose failure is a typed error, and whose retry/idempotency policy lives at the transport layer.

```ruby
class ExternalBillingClient
  TIMEOUT = 5.seconds

  def initialize(transport:)
    @transport = transport
  end

  def charge(order)
    @transport.post("/charges", timeout: TIMEOUT) do |request|
      request.headers["Idempotency-Key"] = "order-#{order.id}"
      request.body = { order_id: order.id, amount_cents: order.total_cents }
    end
  end

  def charge!(order)
    response = charge(order)
    raise ApiError.new(:provider_declined, :unprocessable_entity) unless response.success?

    response
  end
end

# Controllers depend on the typed error, not on transport exceptions:
#   rescue_from ApiError -> { |e| render json: { error: e.code }, status: e.status }
```
