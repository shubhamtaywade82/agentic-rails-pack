# Rails Reek Configuration Template

A complete `.reek.yml` for a Rails project, tuned to avoid false positives
on Rails conventions while catching genuine OO design smells.

```yaml
# .reek.yml — Rails-friendly Reek configuration
detectors:
  IrresponsibleModule:
    enabled: false  # Rails controllers/models don't need module-level comments

  InstanceVariableAssumption:
    exclude:
      - "app/controllers/**/*"  # Rails controllers legitimately use @ivars
      - "app/views/**/*"
      - "app/mailers/**/*"

  UtilityFunction:
    exclude:
      - "app/helpers/**/*"  # Helpers are utility functions by design
      - "db/migrate/**/*"

  FeatureEnvy:
    exclude:
      - "app/serializers/**/*"  # Serializers reference other objects' data

  TooManyStatements:
    exclude:
      - "db/migrate/**/*"  # Migrations are linear by design
      - "app/controllers/concerns/**/*"

  NestedIterators:
    exclude:
      - "db/seeds.rb"

  DuplicateMethodCall:
    max_calls: 2
    exclude:
      - "app/controllers/**/*"  # render/redirect patterns repeat legitimately

  LongParameterList:
    max_params: 4
    exclude:
      - "app/controllers/**/*"  # Rails actions receive params via request

directories:
  "app/controllers":
    Attribute:
      enabled: false
  "db/migrate":
    IrresponsibleModule:
      enabled: false
    TooManyStatements:
      enabled: false
    UncommunicativeMethodName:
      enabled: false
  "spec/support/**/*":
    UtilityFunction:
      enabled: false

# Legacy baseline: generate with `reek -t > .reek_todo.yml`
# and shrink it like .rubocop_todo.yml
```

## Notes

- Adjust `max_params` and `max_calls` to your team's tolerance.
- Use `reek -t` on a legacy codebase to generate a baseline todo file.
- Run Reek through RubyCritic in CI for unified branch-delta gating.
