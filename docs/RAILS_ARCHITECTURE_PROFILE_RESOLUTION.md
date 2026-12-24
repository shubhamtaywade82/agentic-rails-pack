# Rails Architecture Profile Resolution

**Status:** Proposed resolver contract  
**Schema version:** 1  
**Resolver:** `RubyAgentSkills::ArchitectureProfile`  
**CLI:** `bin/rails-architecture-profile`  
**Profile catalog:** `data/architecture/consumer-profiles.yml`  
**Declaration schema:** `data/architecture/consumer-profile-config.schema.json`

## Purpose

The profile resolver turns the consumer-profile catalog into a repository-specific architecture report. It inspects repository evidence, optionally accepts an explicit architecture declaration, resolves the effective RA-* standards, and maps those standards to the enforcement controls that the consuming application would need to adopt.

It does not install tools, execute application controls, choose test frameworks, or alter Stack Pack command configuration. It is a discovery and planning capability—not an architecture certification.

## Quick use

From a checkout of this pack:

```bash
ruby bin/rails-architecture-profile --root /path/to/rails-app
```

Validate the pack's architecture catalogs independently:

```bash
ruby bin/rails-architecture-profile --validate-catalogs
```

The command writes one JSON report to stdout. It does not modify the target repository. The resolver uses the pack's own catalog files by default; callers of the Ruby API may pass `pack_root:` when using another verified checkout.

## Explicit declaration

A repository may add `.rails-architecture.yml` at its root when the architecture is known and should not be inferred from incomplete filesystem evidence.

```yaml
schema_version: 1
base_profile: layered-rails-application
overlays:
  - rails-api-integration-platform
rationale: >-
  The application has explicit presentation/application/domain boundaries,
  and its versioned API is consumed by external clients.
```

Allowed base profiles are:

- `vanilla-rails-monolith`
- `layered-rails-application`
- `modular-monolith`
- `distributed-rails-system`

The current optional overlay is `rails-api-integration-platform`. It may be combined with any allowed base profile, subject to the machine-readable compatibility list.

The declaration requires a non-empty rationale. Unknown keys, invalid IDs, duplicate overlays, malformed YAML, and incompatible overlays fail closed. Declaration paths must remain inside the repository root; existing symlink targets that resolve outside it are rejected. Missing or unreadable catalog roots return a structured validation failure. A declaration does not override a stronger contradictory repository signal silently: the report becomes `declared_conflict` and records the conflicting signal for review.

The JSON Schema validates field shape and allowed IDs. The resolver additionally checks overlay compatibility against the current profile registry; JSON Schema alone is not the compatibility authority.

## Discovery evidence

The resolver currently inspects:

| Evidence | Interpretation |
|---|---|
| Root `Gemfile` + `config/application.rb` | Rails application root |
| Rails applications below `apps/*` or `services/*` | Multiple application roots; relationship may be distributed or workspace-based |
| `packwerk.yml` plus multiple `package.yml` files under `packs/` or `packages/` | Declared package boundaries; strong modular-monolith signal |
| Multiple isolated Rails engines | Medium-confidence modular-monolith candidate only; not selected automatically |
| `Archspec.rb` with `architecture :rails`, multiple components and dependency rules | Layered Rails application |
| `Archspec.rb` with `architecture :vanilla_rails` | Explicit vanilla-monolith declaration |
| API routes/controllers | API entry-point candidate only |
| OpenAPI/Swagger file | Supporting API-contract evidence, not proof of external consumers |
| Webhook handler with signature/payload verification cues | Strong API/integration overlay signal |

Directories such as `app/services`, the presence of Redis, or a background-job adapter do not establish an architecture profile. Multiple Rails applications are not automatically labelled a distributed system; their relationship must be confirmed.

The discovery set is intentionally evidence-based and conservative. Multiple isolated engines are surfaced as a candidate but do not select a modular monolith without stronger package/layer evidence or an explicit declaration. It does not infer business ownership, security correctness, production topology, supported external consumers, or the absence of undocumented boundaries.

## Resolution states

| State | Meaning | Automation guidance |
|---|---|---|
| `declared` | Valid explicit base profile and overlays | Use the declared selection; retain evidence |
| `declared_conflict` | A declared profile conflicts with stronger detected boundary evidence | Stop for architecture review; do not silently rewrite the declaration |
| `inferred` | Repository evidence supports a base profile | Use as a recommendation; review signals before consequential changes |
| `provisional` | Rails app exists but no strong boundary evidence; vanilla is only a fallback | Low confidence; ask for confirmation before architecture-changing work |
| `ambiguous` | Multiple Rails application roots exist and their relationship is unknown | No base profile is selected; resolve workspace/application scope |
| `not_rails_application` | No Rails application root or recognized nested Rails apps | Do not apply Rails profile standards |
| `invalid_declaration` | Explicit declaration is malformed or unsupported | Fail closed; correct the declaration |
| `invalid_catalog` | Pack catalog validation failed | Do not resolve against invalid policy data |
| `discovery_error` | Filesystem, parsing, or other discovery operation failed | Report the error; do not invent a selection |

Confidence belongs to each selected or candidate profile:

- **High:** explicit declaration, or strong executable boundary evidence such as Packwerk package manifests or layered ArchSpec constraints.
- **Medium:** supporting structure exists but still requires domain/ownership confirmation.
- **Low:** provisional fallback or weak signals.

The report preserves signal IDs, evidence paths, rationale, conflicts and warnings so an agent can explain why a profile was suggested.

## Effective standards

The resolver merges requirements in this order:

1. Universal baseline.
2. Base profile ancestors, from parent to child.
3. Selected base profile.
4. Explicitly selected capability overlays.

Requirement precedence is `required > recommended > conditional`. A child may promote an inherited conditional/recommended rule, but the catalog validator rejects a downgrade of an inherited requirement. Duplicate rule IDs are merged; sources and conditional explanations are retained.

When no base profile can be selected (for example, `ambiguous`), the report leaves `base_profile` empty and does not apply any base-profile or overlay requirements. It still returns the universal baseline standards because those apply independently of the selected architecture. No API/integration overlay is inferred for an ambiguous multi-application repository.

## Enforcement plan and evidence

For every effective RA-* rule the resolver returns the enforcement classification, owning skill(s), controls, consumer setup, lifecycle stage, failure policy and:

```json
{
  "rule_id": "RA-003",
  "requirement": "required",
  "classification": "opt_in_deterministic",
  "controls": ["archspec", "packwerk", "zeitwerk_check"],
  "outcome": "not_assessed"
}
```

`not_assessed` means the resolver has only mapped the relevant control. It has not installed or executed it against the consuming application. It is not a pass, not a failed check, and not an accepted risk. A later workflow may replace it with a recorded outcome only after retaining target repository/revision, tool/version, exact command, exit status and evidence location according to the Enforcement Matrix.

The resolver never assumes that a tool listed by the pack exists in the consumer. It does not claim that Brakeman, ArchSpec, Packwerk, strong_migrations, Bullet, OpenAPI checks, telemetry, or provider controls are configured unless the consuming repository's own evidence establishes that fact.

## JSON report contract

Top-level fields:

- `schema_version`: resolver report schema, currently `1`.
- `repository`: inspected root, Rails-app flag, nested app roots.
- `profile_selection`: status, base profile, overlays, candidates, signals, conflicts and warnings.
- `effective_standards`: resolved RA-* requirements, conditions and provenance.
- `enforcement_plan`: relevant control metadata with initial `not_assessed` outcome.
- `runtime_context`: output from the existing runtime profile inspector (Ruby, Rails, Bundler, CI and evidence files).
- `catalog_validation`: validation result and catalog counts.
- `warnings`: non-fatal discovery and selection caveats.

Do not treat an omitted or empty set of standards as proof that no standards apply; inspect `profile_selection.status` and catalog validation first.

## Exit codes

| Exit | Meaning |
|---:|---|
| `0` | A report was produced; selection may still be provisional, inferred, or not applicable |
| `2` | Invalid arguments, invalid declaration/catalog, or discovery error |
| `3` | Human resolution required: ambiguous topology or declared/detected conflict |

Use the JSON status and warnings as the detailed contract; exit codes are only a coarse process signal.

## Non-goals and boundaries

- Does not edit `.rails-architecture.yml` or any application file.
- Does not install dependencies or enforce CI controls in a consumer.
- Does not choose RSpec versus Minitest or alter test commands.
- Does not modify `stack-pack/agentic-rails-pack/profile.yml`, `profile.json`, or Pack commands.
- Does not classify every Rails application shape from directory naming alone.
- Does not replace an S2/S3 IDD, ADR, security review, or owner approval.

The resolver is a preflight input for an agent's planning phase. Detailed implementation instructions remain with the existing owner skills; the standards, decision and enforcement catalogs remain the shared policy source.
