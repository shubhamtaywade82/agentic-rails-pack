# Sorbet Seam Setup

Step-by-step Sorbet configuration for a high-blast-radius Rails seam.

## 1. Add gems

```ruby
# Gemfile
gem "sorbet-static", require: false
gem "sorbet-runtime"
gem "tapioca", require: false, group: :development
```

## 2. Initialize

```bash
bundle exec tapioca init
bundle exec tapioca dsl
```

## 3. Configure the seam directory

```text
# sorbet/config
--dir
app/models/concerns/money_arithmetic.rb
app/services/billing
app/models/invoice.rb
```

## 4. Add typed strict to seam files

```ruby
# typed: strict
# app/services/billing/charge_invoice.rb

sig { params(invoice: Invoice, actor_id: Integer).returns(T::Boolean) }
def call(invoice, actor_id)
  # ...
end
```

## 5. Wire into the quality gate

```bash
# bin/rails-quality-gate --mode=pr section:
if [ -f sorbet/config ]; then
  run_step "Sorbet typecheck" bundle exec srb tc
fi
```

## RBS+Steep alternative for shared gems

```bash
bundle exec rbs prototype rb lib/my_gem/ > sig/my_gem.rbs
bundle exec steep check
```

Use this path when the consuming artifact is a shared gem, not a Rails
monolith seam.
