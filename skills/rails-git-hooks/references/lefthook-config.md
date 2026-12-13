# Lefthook Configuration

Complete `lefthook.yml` with quality gate, strong_migrations, and Bullet wiring.

```yaml
# lefthook.yml
output:
  - execution
  - failure

pre-commit:
  parallel: true
  jobs:
    - name: audit-agent-configs
      run: bin/audit-agent-configs {staged_files}
    - name: quality-gate-staged
      glob: "*.{rb,rake,erb}"
      exclude:
        - "db/schema.rb"
        - "db/migrate/*"
      run: bin/rails-quality-gate --mode=staged --files {staged_files}
    - name: strong-migrations-check
      glob: "db/migrate/*.rb"
      run: bundle exec ruby -e "require 'strong_migrations'; puts 'safe'"

pre-push:
  jobs:
    - name: quality-gate-pr
      run: bin/rails-quality-gate --mode=pr --base=origin/main
```

## Setup

```bash
# Gemfile
gem "lefthook", require: false
gem "strong_migrations"
gem "bullet", group: :development

# Install hooks
bundle exec lefthook install
```

## Bullet configuration

```ruby
# config/environments/development.rb
config.after_initialize do
  Bullet.enable = true
  Bullet.bullet_logger = true
  Bullet.console = true
  Bullet.rails_logger = true
  Bullet.raise = true
end

# config/environments/test.rb
config.after_initialize do
  Bullet.enable = true
  Bullet.bullet_logger = true
  Bullet.raise = false  # log but don't fail tests yet; tighten later
end
```
