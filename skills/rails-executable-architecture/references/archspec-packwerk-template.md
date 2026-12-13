# ArchSpec + Packwerk Reference Template

Adapt for the consuming Rails project's architecture classification.

## Variant 1: Vanilla Rails (Archspec.rb)

```ruby
# Archspec.rb — Vanilla Rails (37signals / Manrubia model)
architecture :vanilla_rails
todo "archspec_todo.yml"

component :jobs, in: "app/jobs/**/*.rb"
jobs.cannot_reference_constants "Current",
  because: "pass explicit context arguments to jobs instead of reading Current"

component :api_controllers, in: "app/controllers/api/**/*.rb"
api_controllers.must_be_empty(
  because: "serve HTML and JSON from the same RESTful controllers via respond_to"
)
```

## Variant 2: Disciplined Layered Rails (Archspec.rb)

```ruby
# Archspec.rb — Disciplined Layered Rails (Dementyev model)
architecture :rails, controller_api: %i[render redirect_to session cookies flash]
todo "archspec_todo.yml"

component :controllers, in: "app/controllers/**/*.rb"
component :models,      in: "app/models/**/*.rb"
component :queries,     in: "app/queries/**/*.rb"
component :forms,       in: "app/forms/**/*.rb"
component :policies,    in: "app/policies/**/*.rb"
component :services,   in: "app/services/**/*.rb"
component :jobs,        in: "app/jobs/**/*.rb"

models.cannot_use :controllers, :forms, :policies, :services,
  because: "domain models must not depend on higher application or presentation layers"

services.cannot_call :render, :redirect_to, :params, :session, :cookies, :flash,
  because: "services must remain HTTP-agnostic"

queries.can_only_use :models,
  because: "query objects belong strictly to the data layer"

jobs.cannot_reference_constants "Current",
  because: "background jobs must receive explicit serializable IDs and actor context"
```

## Variant 3: Packwerk Package (packs/billing/package.yml)

```yaml
# packs/billing/package.yml
enforce_dependencies: strict
enforce_privacy: true

# The only constants other packs may reference:
public_api:
  - packs/billing/app/models/invoice.rb
  - packs/billing/app/services/charge_invoice.rb

dependencies:
  - packs/catalog
  - packs/shared
```

## CI enforcement

```bash
# ArchSpec: shrink-only baseline + violation check
bundle exec archspec check --check-todo

# Packwerk: boundary check (fails on cross-pack private reference)
bundle exec packwerk check
```
