# Rails Routing changes

Reference for the `rails-routing` skill. Load it on demand. The operating rules, invariants, and verification steps stay in the skill's `SKILL.md`.

## Rails Routing changes

Routing changes must make route precedence, routing constraints, URL helper contracts, and mounted boundaries explicit when those behaviors are part of the public contract.

For deep Rails routing changes:
- inspect resolved Rails/Ruby versions, the effective route table, route-loader files, controller namespaces, helper call sites, constraints, authentication/authorization conventions, localized/host-aware routing, and routing/request tests;
- classify the boundary as precedence, resource hierarchy, nested/shallow routing, namespace/scope, constraint, helper generation, concern, direct/resolve mapping, mounted endpoint, redirect/catch-all, or route testing;
- treat route declaration order as executable behavior because the first matching route wins; inspect generic dynamic routes before adding literal/static routes;
- use nested routes only when parent identity is part of the public addressing contract and evaluate shallow member routes when child identity is sufficient;
- keep namespace, path, controller module, and helper-name dimensions explicit instead of assuming namespace is always the desired scope;
- keep segment/request/custom constraints cheap, deterministic, side-effect free, and separate from authorization and business validation;
- treat generated path/url helpers and polymorphic/direct/resolve generation as public application contracts when callers depend on them;
- use routing concerns only for stable shared route capabilities and inspect their expanded route surface;
- review mounted Rack/engine boundaries for ownership, route precedence, helpers/proxies, authentication, authorization, and failure behavior;
- keep wildcard/catch-all routes last or explicitly ordered and test important negative cases;
- use route assertions for generation/recognition and request/system tests for cross-layer dispatch behavior;
- do not claim routing correctness from routes.rb source alone; verify the effective route table and important dispatch/generation contracts.
