# Deployment Preparation, Production Configuration, and Feature-Flag Lifecycle

_Consolidated from `rails-deployment` and extended with the feature-flag lifecycle._

## Configuration and secrets

- Separate code and configuration from secrets (`RAILS_MASTER_KEY`, provider tokens).
- Verify required environment variables at boot without printing their values; never commit secrets.

## Production database migration readiness

Before running migrations in production, inspect: lock duration, table size, index creation (`algorithm: :concurrently`), default/backfill strategy, nullable transitions, compatibility between old and new application code during rolling deploys, and rollback expectations. A migration that passes locally can still block production writes.

## Release procedure

A robust release specifies: (1) reproducible build artifact, (2) dependency installation (`BUNDLE_FROZEN`), (3) database migration strategy, (4) asset/static preparation, (5) process startup, (6) `/up` and readiness checks, (7) structured logs/metrics, and (8) rollback vs roll-forward criteria.

## Runtime verification and failure discipline

Check application boot, DB connectivity, routes, background job workers, external service auth, asset serving, and error logs. Never claim deployment success from CI alone. On failure, capture exact command, exact error, stage, environment, and recent changes before debugging.

## Kamal 2 and Rails 8 deployment defaults

Rails 8 apps are commonly provisioned with Kamal 2 and Thruster (Rails 8.1 adds registry-free Kamal workflows for suitable topologies). Treat proxy config, secret injection, healthchecks, and rollback as deployment contracts:

```yaml
# config/deploy.yml (Kamal 2)
service: billing-app
image: registry.example.com/billing-app

servers:
  web:
    hosts:
      - 203.0.113.10

registry:
  username: deploy
  password:
    - KAMAL_REGISTRY_PASSWORD

env:
  clear:
    RAILS_LOG_TO_STDOUT: "1"
  secret:
    - RAILS_MASTER_KEY

proxy:
  healthcheck:
    path: /up
```

## Feature-flag lifecycle

Feature flags decouple code deployment from feature exposure, never authorization or persistence invariants:

1. **Targeting contract:** bind flag evaluation to an explicit immutable actor/tenant/request context; fail closed (`off`) when the flag store or adapter is unreachable.
2. **Authorization & job boundaries:** re-evaluate authorization separately from feature flags; pass explicit intent rather than stale flag snapshots into background jobs unless intentional consistency requires fixing a rollout decision at enqueue time.
3. **Kill switches:** separate operational kill switches (circuit-breaking external integrations or heavy paths cleanly) from gradual user-cohort rollouts.
4. **Retirement:** assign an owner and expiry/removal issue when introducing a flag; remove dead branches, stale tests, and adapter keys promptly after 100% rollout so dead paths do not rot.
