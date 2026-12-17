# Cross-Boundary Authorization Composition

Execution-boundary reference for `rails-authorization`: use when a security-sensitive operation spans controllers, services, background jobs, APIs, Action Cable, engines, operational tasks, events, caches, or delegated capabilities.

## Core invariant

Every entry point reaching a protected operation must pass an equivalent authoritative boundary:

`authorize(actor, action, resource, context) -> allow | deny`

Never treat a controller check as proof that a service, job, event consumer, engine, task, or channel is authorized. Never treat possession of an ID, Global ID, signed token, role name, or tenant ID as authorization by itself.

## Boundary contracts

| Boundary | Required enforcement |
|---|---|
| Resource lookup | Compose authorized tenant/ownership scopes before `find`; avoid leaking foreign existence via distinct errors. |
| Controller and service parity | Authorize at the service boundary for multi-entry workflows or require an explicit verified capability/context object. |
| Background jobs & event consumers | Pass stable identifiers rather than bearer credentials; re-resolve actor, membership, tenant, and resource state on execution and fail closed if stale or revoked. |
| APIs & GraphQL | Establish authenticated identity and tenant, resolve authorized scope, authorize every type/field/mutation, and map denial status deliberately (`403`/`404`). |
| Action Cable & realtime | Authorize on connection (`identified_by`), channel `subscribed`, stream resolution, and state-mutating actions separately. |
| Mountable engines & Railties | Verify engine controllers, routes, policies, and resources explicitly; host controller `before_action` filters do not cover isolated engines. |
| Operational & maintenance tasks | Require explicit operator identity, environment gates, and audit logging on sensitive `bin/rails runner` or Rake workflows. |
| Capability propagation | Pass narrow, short-lived, scope- and audience-bounded capability objects rather than ambient globals or serialized session credentials. |
| Authorization caching | Include actor, tenant/context, action, resource version, and policy/permission version in cache keys with immediate invalidation or bounded TTL on revocation. |
| Audit evidence | Record allow/deny outcomes at the authoritative boundary with correlation ID and bounded reason codes, omitting secrets and raw payloads. |

## Cross-boundary re-authorization example

```ruby
class DestroyTenantResourceJob < ApplicationJob
  def perform(actor_id, resource_id)
    actor = User.find(actor_id)
    resource = Resource.find(resource_id)

    # Re-authorize on execution: request-time checks can go stale before the job runs.
    raise AuthorizationError, "cross-tenant access" unless resource.tenant_id == actor.tenant_id

    resource.destroy!
  end
end

class ResourcesController < ApplicationController
  def destroy
    resource = current_tenant.resources.find(params[:id])
    DestroyTenantResourceJob.perform_later(current_user.id, resource.id)
    head :accepted
  end
end
```

## Cross-boundary verification checklist

Test allow and deny paths across every reachable surface:
- direct service invocation outside controller requests;
- delayed job / replayed event execution after role revocation or tenant transfer;
- stale authorization cache keys after membership/ownership changes;
- isolated engine routes, API endpoints, realtime channel streams, and operational commands;
- consistent enumeration-safe denial behavior (`403` vs `404` / discarded job / rejected subscription).
