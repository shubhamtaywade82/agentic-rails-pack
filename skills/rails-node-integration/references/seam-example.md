# Seam example

Reference for the `rails-node-integration` skill. Load it on demand for a complete request/response example across the Rails/Node boundary. The operating rules, invariants, and verification steps stay in the skill's `SKILL.md`.

## Reference example

The Rails side of an HTTP seam. Rails owns the contract and renders an RFC 9457 problem+json error envelope the Node consumer maps 1:1; the correlation ID echoes back across the boundary.

```ruby
# app/controllers/api/v1/refunds_controller.rb
module Api
  module V1
    class RefundsController < Api::BaseController
      before_action :set_order

      # POST /api/v1/orders/:order_id/refunds — called by the Node BFF with a
      # forwarded session cookie and CSRF token.
      def create
        refund = @order.refunds.create!(refund_params)
        render json: RefundSerializer.new(refund).as_json, status: :created
      rescue ActiveRecord::RecordInvalid => e
        render_problem(422, "https://example.com/errors/validation",
                        "Validation failed.",
                        e.record.errors.map { |error| { field: error.attribute, message: error.message } })
      end

      private

      def set_order
        @order = policy_scope(Order).find(params[:order_id])
      rescue ActiveRecord::RecordNotFound
        render_problem(404, "https://example.com/errors/not-found", "Order not found.", [])
      end

      def refund_params
        params.expect(refund: [:amount_cents, :reason])
      end
    end
  end
end

# app/controllers/concerns/problem_json.rb — the seam's error contract.
module ProblemJson
  extend ActiveSupport::Concern

  def render_problem(status, type, detail, errors)
    response.set_header("X-Request-ID", request.request_id) if request.request_id
    render json: { type:, title: Rack::Utils::HTTP_STATUS_CODES[status], status:, detail:, errors: },
           status:, content_type: "application/problem+json"
  end
end

# config/initializers/session_store.rb — the cross-origin cookie contract for
# a Node BFF on another origin. Without SameSite=None the browser silently
# drops the cookie and auth fails mysteriously.
# Rails.application.config.session_store :cookie_store,
#   cookie: { same_site: :none, secure: true, httponly: true }
```

The Node side of the same seam (owned by `node-agent-skills / node-ruby-integration`; shown here only as the contract this skill must satisfy):

```ts
// The Node BFF consumer: forwards credentials, maps the problem envelope.
const response = await fetch(`${railsBaseUrl}/api/v1/orders/${orderId}/refunds`, {
  method: "POST",
  credentials: "include",                       // session cookie crosses origins
  headers: {
    "Content-Type": "application/json",
    "X-CSRF-Token": csrfToken,                  // forwarded from the token endpoint
    "X-Request-ID": requestId,                  // correlation ID propagates
  },
  body: JSON.stringify({ refund: { amount_cents, reason } }),
});
if (!response.ok) {
  const problem = await response.json();       // RFC 9457 problem+json from Rails
  throw new RailsProblemError(problem.errors); // [{ field, message }]
}
```
