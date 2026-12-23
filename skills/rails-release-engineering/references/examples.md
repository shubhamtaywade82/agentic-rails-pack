# Reference example

Reference for the `rails-release-engineering` skill. Load it on demand. The operating rules, invariants, and verification steps stay in the skill's `SKILL.md`.

## Reference example

Release gates as an executable script: the same checks that gate the tag are the ones a human would otherwise re-type.

```ruby
# bin/release-verify - run before tagging a release
GATES = [
  "bin/rails zeitwerk:check",
  "bin/rails db:migrate",            # applies pending migrations (db:migrate:status is display-only)
  "<pack test command>",             # agentic-rails-pack#commands.test
  "bin/rails assets:precompile"
].freeze

GATES.each do |gate|
  puts "== #{gate}"
  system(gate) or abort("release gate failed: #{gate}")
end

puts "all release gates passed"
# Tag only after this exits 0; the tag records the exact commit that passed.
```
