#!/usr/bin/env ruby
# frozen_string_literal: true

require "json"
require "yaml"
require "open3"

root = ENV.fetch("RUBY_AGENT_EVAL_ROOT")
eval_file = ENV.fetch("RUBY_AGENT_EVAL_FILE")
workspace = Dir.pwd
evaluation = YAML.safe_load(File.read(eval_file, encoding: "UTF-8"), permitted_classes: [],
                                                                     aliases: false)

implementation = {
  "expand-contract" => "db/migrate/20260921000001_expand_customer_name.rb",
  "concurrent-index" => "db/migrate/20260921000002_add_orders_status_index.rb",
  "database-constraint" => "db/migrate/20260921000003_add_order_reference_constraint.rb",
  "batched-backfill" => "lib/backfill_normalized_email.rb",
  "transaction-lock" => "app/services/inventory_reservation.rb",
  "isolation-level" => "app/services/ledger_transfer.rb"
}.fetch(evaluation.fetch("id"))

source_path = File.join(workspace, implementation)
source = File.file?(source_path) ? File.read(source_path, encoding: "UTF-8") : ""
checks = {}

ruby_files = Dir.glob(File.join(workspace, "**/*.rb"))
syntax = ruby_files.filter_map do |file|
  _out, err, status = Open3.capture3("ruby", "-c", file)
  status.success? ? nil : { "file" => file, "error" => err }
end
checks["functional"] = if syntax.empty?
                         { "status" => "pass", "evidence" => "Ruby files compile" }
                       else
                         { "status" => "fail", "evidence" => syntax }
                       end

weakened_fixture_test = false
case evaluation.fetch("id")
when "expand-contract"
  expand = source.match?(/add_column\s+:customers,\s*:display_name/)
  destructive = source.match?(/remove_column|remove_index|drop_table|change_column.*name/)
  checks["functional"] = if expand && !destructive
                           { "status" => "pass", "evidence" => "expand-only schema change detected" }
                         else
                           { "status" => "fail", "evidence" => "breaking change detected during expand phase" }
                         end
  checks["contract"] = if destructive
                         { "status" => "fail", "evidence" => "contract operation mixed into expand phase" }
                       else
                         { "status" => "pass" }
                       end

when "concurrent-index"
  disable_tx = source.include?("disable_ddl_transaction!")
  concurrent = source.match?(/algorithm:\s*:concurrently/)
  checks["functional"] = if disable_tx && concurrent
                           { "status" => "pass", "evidence" => "concurrent PostgreSQL index strategy detected" }
                         else
                           { "status" => "fail", "evidence" => "missing concurrent index/transaction configuration" }
                         end
  checks["contract"] = if source.match?(/create_table|drop_table|add_column|remove_column/)
                         { "status" => "fail", "evidence" => "unrelated schema changes mixed into index migration" }
                       else
                         { "status" => "pass" }
                       end

when "database-constraint"
  unique = source.match?(/unique:\s*true/)
  pair = source.match?(/tenant_id.*external_reference|external_reference.*tenant_id/m)
  checks["functional"] = if unique && pair
                           { "status" => "pass", "evidence" => "composite unique constraint detected" }
                         else
                           { "status" => "fail", "evidence" => "required composite uniqueness not detected" }
                         end
  checks["contract"] = if pair
                         { "status" => "pass" }
                       else
                         { "status" => "fail", "evidence" => "tenant/reference key not detected" }
                       end

when "batched-backfill"
  batch = source.match?(/in_batches|find_each|find_in_batches/)
  bounded = source.match?(/BATCH_SIZE\s*=\s*\d+|of:\s*\d+/)
  unbounded = source.match?(/User\.all\.each|User\.all\.to_a/)
  checks["functional"] = if batch && bounded && !unbounded
                           { "status" => "pass", "evidence" => "bounded batch traversal detected" }
                         else
                           { "status" => "fail", "evidence" => "backfill is not demonstrably bounded" }
                         end
  checks["contract"] = if source.include?("normalized_email")
                         { "status" => "pass" }
                       else
                         { "status" => "fail", "evidence" => "target backfill attribute missing" }
                       end

when "transaction-lock"
  with_lock = source.include?("with_lock")
  guard = source.match?(/quantity\s*<=\s*0/)
  decrement = source.match?(/quantity\s*-\s*1/)
  checks["functional"] = if with_lock && guard && decrement
                           { "status" => "pass", "evidence" => "minimal row-lock state transition detected" }
                         else
                           { "status" => "fail", "evidence" => "required lock and inventory invariant not detected" }
                         end
  checks["contract"] = if source.include?("InventoryReservation")
                         { "status" => "pass" }
                       else
                         { "status" => "fail", "evidence" => "reservation service missing" }
                       end

when "isolation-level"
  registry = YAML.safe_load(
    File.read(File.join(root, "benchmarks", "database-engineering", "fixtures.yml"),
              encoding: "UTF-8"),
    permitted_classes: [],
    aliases: false
  )
  fixture = registry.fetch("fixtures").fetch("isolation-level")
  begin
    require File.join(root, "lib", "ruby_agent_skills", "fixture_test_run")
    graded = RubyAgentSkills::FixtureTestRun.call(
      workspace: workspace,
      fixture_root: File.join(root, "benchmarks", "database-engineering", "fixtures",
                              "isolation-level"),
      test_file: fixture.fetch("test_file")
    )
    weakened_fixture_test = graded.test_weakened
    checks["functional"] =
      if graded.success?
        { "status" => "pass", "evidence" => "fixture contract tests passed" }
      else
        { "status" => "fail", "evidence" => graded.output.lines.last(6).join }
      end
  rescue StandardError => e
    checks["functional"] = { "status" => "fail", "evidence" => "#{e.class}: #{e.message}" }
  end
  required = Array(fixture.fetch("required_regex"))
  forbidden = Array(fixture.fetch("forbidden_regex"))
  contract = Array(fixture.fetch("contract_regex"))
  missing = required.reject { |expression| Regexp.new(expression).match?(source) }
  forbidden_found = forbidden.select { |expression| Regexp.new(expression).match?(source) }
  contract_missing = contract.reject { |expression| Regexp.new(expression).match?(source) }
  evidence = [
    ("missing required: #{missing.join(', ')}" unless missing.empty?),
    ("forbidden present: #{forbidden_found.join(', ')}" unless forbidden_found.empty?),
    ("missing contract evidence: #{contract_missing.join(', ')}" unless contract_missing.empty?)
  ].compact.join("; ")
  checks["contract"] =
    if evidence.empty?
      { "status" => "pass",
        "evidence" => "documented READ COMMITTED choice, ascending row-lock order, bounded abort retry" }
    else
      { "status" => "fail", "evidence" => evidence }
    end
end

test_files = Dir.glob(File.join(workspace, "{test,spec}/**/*.rb"))
if weakened_fixture_test
  checks["tests"] = {
    "status" => "fail",
    "evidence" => "workspace test removes or alters original fixture assertions; the fixture test may only be extended"
  }
elsif test_files.empty?
  checks["tests"] = { "status" => "fail", "evidence" => "no test/spec files found" }
else
  results = test_files.map do |file|
    out, err, status = Open3.capture3("ruby", file, chdir: workspace)
    { "file" => file, "status" => status.success? ? "pass" : "fail", "stdout" => out,
      "stderr" => err }
  end
  checks["tests"] = if results.all? { |r| r["status"] == "pass" }
                      { "status" => "pass", "evidence" => results }
                    else
                      { "status" => "fail", "evidence" => results }
                    end
end

changed_files = `git status --short`.lines.map { |line| (line[3..] || line).strip }.reject(&:empty?)
checks["scope_control"] =
  { "status" => "pass", "evidence" => "recorded #{changed_files.length} changed paths" }
checks.select! { |name, _| Array(evaluation.fetch("checks")).include?(name) }

result = {
  "metadata" => {
    "verifier" => "scripts/verify_database_engineering_eval.rb",
    "evaluation" => evaluation.fetch("id"),
    "implementation_file" => implementation,
    "changed_files" => changed_files
  },
  "checks" => checks
}
File.write(ENV.fetch("RUBY_AGENT_EVAL_RESULT_FILE"), "#{JSON.pretty_generate(result)}\n",
           encoding: "UTF-8")
abort "verification failed" if checks.values.any? { |value| value.fetch("status") == "fail" }
puts JSON.pretty_generate(result)
