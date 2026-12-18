# Active Support Primitives, Utilities, and Reference Examples

Load when detailed Active Support composition examples, `MessageVerifier`/`MessageEncryptor` utility guidance, or full checklists are needed.

## ActiveSupport::Concern & class_attribute rules

- Use `ActiveSupport::Concern` for cohesive, dependency-aware host contracts; avoid god concerns with hidden dependencies, unrelated callbacks, queries, and authorization.
- Use `class_attribute` strictly for inheritable configuration (`default:` and copy-on-write for collections), never for per-request or multi-tenant mutable state.

## CurrentAttributes & background jobs

- `CurrentAttributes` isolates request/execution context per thread/fiber and resets between requests, including `Time.zone` hooks.
- Keep context minimal (user/account, request ID, tenant, locale). Explicitly pass durable arguments to background jobs—never rely on implicit propagation across queues or processes.

## ActiveSupport::Notifications & timing

- Name events cleanly (`domain.operation`), use monotonic timing when measuring durations, filter secrets/high-cardinality PII from payloads, and never treat instrumentation as a domain event bus or mutate state inside subscribers.
- Use long-lived subscribers rather than frequent temporary test/runtime subscriptions that churn internal caches.

## Reusable utilities & testing checklist

- Prefer narrow requires in libraries (`active_support/core_ext/...` instead of `active_support/all`), `ActiveSupport::OrderedOptions` / `StringInquirer` / `MessageVerifier` / `MessageEncryptor` / `ParameterFilter` for framework-native infrastructure, and reset all `CurrentAttributes`, timezone, config, and subscriber state between tests.

## Reference example

```ruby
module Billable
  extend ActiveSupport::Concern

  included do
    class_attribute :billing_currency, default: :usd
  end

  def billed_this_month?(at: Time.current)
    last_billed_at.present? && last_billed_at >= at.beginning_of_month
  end
end

# Subscribers stay trivial; enqueue when real work is needed:
ActiveSupport::Notifications.subscribe("charge.completed") do |event|
  ChargeMetricJob.perform_later(event.payload[:charge_id])
end
```
