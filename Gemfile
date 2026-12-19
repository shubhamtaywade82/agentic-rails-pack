# frozen_string_literal: true

source "https://rubygems.org"

# Lint toolchain for this repository (see .rubocop.yml). The skill library,
# validators, and benchmark harness use only the Ruby standard library.
group :test do
  gem "rspec", "~> 3.13"
end

group :lint do
  # parallel 2.2 dropped MRI 3.2 (its gemspec requires ruby >= 3.3); the pack
  # advertises an MRI 3.2+ runtime floor and rubocop only needs >= 1.10, so
  # the lint bundle stays capped below 2.2.
  gem "parallel", "< 2.2", require: false
  gem "rubocop", "~> 1.90", require: false
  gem "rubocop-minitest", require: false
  gem "rubocop-performance", require: false
  gem "rubocop-rspec", require: false
  gem "rubocop-thread_safety", require: false
end
