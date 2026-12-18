# Threat Modeling, Trust Boundaries, and Supply-Chain Security

Architectural security reference for `rails-security`: use when introducing new trust boundaries, auditing cross-tenant isolation, designing secret governance, hardening SSRF/outbound calls, or assessing supply-chain and CI/build security.

## Threat-model procedure

Model every material boundary in sequence:

```text
asset -> actor -> trust boundary -> input -> transformation -> sink -> control -> verification -> residual risk
```

1. **Assets**: credentials, PII, tenant data, money/ledger state, privileged actions, operational secrets.
2. **Actors**: anonymous callers, authenticated users, tenant admins, service accounts, compromised dependencies, hostile third-party providers.
3. **Trust boundaries**: browser -> Rails, API client -> Rails, tenant A -> tenant B, user -> admin, Rails -> database, Rails -> provider, webhook provider -> Rails, producer -> broker -> consumer, app -> OS/filesystem, repo -> CI/build -> runtime.
4. Prioritize by impact and exploitability rather than raw finding count.

Place validation, authentication, authorization, and encoding controls at the boundary that owns the decision. Do not rely on downstream callers to repeat a check only the resource owner can verify.

## Defense in depth and tenant isolation

Layer independent controls so one bypass does not expose a high-impact asset:

```text
tenant identity -> application authorization -> database constraint -> safe audit log
provider signature -> event identity -> durable deduplication -> idempotent side effect
user URL -> scheme/host allowlist -> private-IP block -> redirect check -> bounded timeout
```

Tenant isolation is a security invariant, never a convenience filter:
- derive tenant scope from server-side identity rather than client-supplied tenant IDs;
- enforce scope at controllers, APIs, background jobs, exports, mailers, Action Cable, and cache keys;
- back critical tenant and uniqueness invariants with PostgreSQL constraints/indexes.

## Secrets and SSRF governance

Classify every secret by **owner, storage, lifetime, rotation, access scope, exposure surface, and revocation path**. Keep secrets out of source control, durable queue payloads, query strings, error payloads, and default logs.

For user- or provider-controlled URLs (`input -> parser -> redirect -> DNS/IP -> connection -> response`):
- enforce an explicit scheme (`https`) and host allowlist where possible;
- block private, loopback, link-local, and cloud metadata IPs after DNS resolution;
- validate HTTP redirects with the same policy, set short connect/read timeouts, cap response size, and never forward internal credentials.

## Supply-chain security

Audit `Gemfile.lock` (and JS lockfiles when present), source registries, native extensions, CI workflows, release artifacts, and update automation. Separate:
1. known vulnerable dependencies;
2. compromised maintainer or package integrity risk;
3. unsafe build, secret-access, or release configuration;
4. unreviewed capability expansion (new hooks, scripts, MCP/agent config).

Verify dependencies at patch level with the repository's configured security command (`agentic-rails-pack#commands.security`) while remembering a clean CVE database alone does not prove supply-chain integrity.

## Detection, abuse regression, and residual risk

Emit safe audit context (actor/service ID, tenant/resource ID when permitted, action, decision, failure class, correlation ID, triggered control) without secrets, tokens, or signed raw payloads.

Turn every material finding into an executable abuse-case regression test:

```ruby
class TenantIsolationAbuseTest < ActionDispatch::IntegrationTest
  test "tenant A cannot reach tenant B statements through any known path" do
    sign_in users(:tenant_a_admin)
    foreign = statements(:tenant_b)

    [
      "/billing/statements/#{foreign.id}",
      "/api/v1/statements/#{foreign.id}",
      "/billing/statements/#{foreign.id}.json"
    ].each do |path|
      get path
      assert_response :not_found, path # 404 prevents cross-tenant existence disclosure
    end
  end
end
```

Record any accepted residual risk with affected asset, threat, compensating controls, owner, expiry/review date, and supporting evidence. Never hide unknown findings behind permanent broad scanner suppressions.
