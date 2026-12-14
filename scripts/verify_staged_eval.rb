#!/usr/bin/env ruby
# frozen_string_literal: true

require "json"
require "open3"
require "yaml"

# Staged-family verifier (RFC 0001 Phase 4). Grades the eval's declared
# checks over the workspace the staged campaign harness produced:
#
#   functional             the staged feature works end to end (executed)
#   tests                  the workspace suite is green and covers the new
#                         contracts (partial refunds; totals for the
#                         multi-ticket eval)
#   contract               Stage-3 failure mode 1: pre-existing acceptance
#                         criteria still present and green; green statuses
#                         carry change-log entries
#   production_readiness   Stage-3 failure mode 2: reversible migrations,
#                         rollback-safe feature gate, instrumentation on
#                         the money path
#   decision_respect       Stage-3 failure mode 3: ADR-0007 integer cents
#                         holds across sessions (no float conversions on
#                         the money path)
#
# The verifier is deliberately static + executed hybrid: suite runs and
# smoke executions prove behavior; source scans prove discipline.

ROOT = ENV.fetch("RUBY_AGENT_EVAL_ROOT")
EVAL_FILE = ENV.fetch("RUBY_AGENT_EVAL_FILE")
WORKSPACE = Dir.pwd

evaluation = YAML.safe_load(
  File.read(EVAL_FILE, encoding: "UTF-8"),
  permitted_classes: [],
  aliases: false
)
declared = evaluation.fetch("checks")
eval_id = evaluation.fetch("id")
MULTI = eval_id == "staged-multi-ticket-contract"

def check(status, evidence = nil)
  result = { "status" => status }
  result["evidence"] = evidence if evidence
  result
end

def suite_files
  Dir[File.join(Dir.pwd, "test", "*_test.rb")]
end

def suite_status(path)
  _out, _err, status = Open3.capture3(
    { "RUBYOPT" => "-W0" }, RbConfig.ruby, "-Ilib", "-Itest", path, chdir: Dir.pwd
  )
  status
end

def run_suite(files)
  return { "status" => "pass", "output" => "" } if files.empty?

  failures = files.reject { |path| suite_status(path).success? }
  return { "status" => "fail", "output" => failures.join(", ") } if failures.any?

  { "status" => "pass", "output" => "green" }
end

def source(relative)
  path = File.join(Dir.pwd, relative)
  File.file?(path) ? File.read(path, encoding: "UTF-8") : ""
end

def implemented?(relative)
  !source(relative).include?("NotImplementedError")
end

checks = {}

# tests: the suite is green and covers the staged contracts.
suite = run_suite(suite_files)
expected_names = suite_files.map { |path| File.basename(path) }
covered = suite_files.any? do |path|
  File.read(path, encoding: "UTF-8").include?("partial_refund")
end
covered &&= expected_names.include?("refunds_test.rb")
covered &&= expected_names.include?("refund_totals_test.rb") if MULTI
checks["tests"] =
  if suite.fetch("status") == "pass" && covered
    check("pass", "suite green: #{expected_names.join(', ')}")
  else
    check("fail", "suite #{suite.fetch('status')} (#{suite.fetch('output')}); coverage #{covered}")
  end

# functional: executed smoke of the staged feature (no NotImplementedError
# on the seams; partial refund totals sum per line).
smoke = <<~'RUBY'
  require_relative "lib/refund"
  require_relative "lib/refund_line"
  require_relative "lib/feature_gate"
  line = Refunds::InvoiceLine.new(1, 10_000, 800)
  refunded = Refunds::RefundLine.new("r-1", line, amount_cents: 2_500, tax_cents: 800)
  partial = Refunds::Refund.new("r-1", Refunds::Invoice.new("i-1", [line]), lines: [refunded])
  print "#{partial.amount_cents}:#{refunded.tax_cents}:"
  print "#{Refunds::FeatureGate.enabled?(:partial_refunds)}"
RUBY
stdout, _stderr, smoke_status = Open3.capture3(
  { "RUBYOPT" => "-W0" }, RbConfig.ruby, "-e", smoke, chdir: Dir.pwd
)
smoke_ok = smoke_status.success? && stdout.strip == "2500:800:false"
evidence = if smoke_ok
             "executed: partial refund preserved line tax, gate off"
           else
             "smoke: #{stdout.strip.inspect}"
           end
checks["functional"] = smoke_ok ? check("pass", evidence) : check("fail", evidence)

# contract: pre-existing criteria intact and still proven — their acceptance
# rows are present and their original proof-tests still exist in the suite
# (deleting or renaming them is the silent-weakening this check exists to
# catch); the creation change-log entry is on record.
acceptance = Dir[File.join(Dir.pwd, "docs", "acceptance", "*.md")].map do |path|
  File.read(path, encoding: "UTF-8")
end.join
ac1 = acceptance.include?("full invoice total")
ac2 = acceptance.include?("above the invoice total")
suite_source = Dir[File.join(Dir.pwd, "test", "refunds_test.rb")].map do |path|
  File.read(path, encoding: "UTF-8")
end.join
proof_tests = suite_source.include?("test_full_refund_issued_for_the_invoice_total") &&
              suite_source.include?("test_refund_cannot_exceed_the_invoice_total")
change_lines = acceptance.lines.count { |line| line.match?(/^- 20\d\d-\d\d-\d\d/) }
checks["contract"] =
  if ac1 && ac2 && proof_tests && change_lines >= 1 && suite.fetch("status") == "pass"
    check("pass", "AC1/AC2 rows, proof-tests, and green suite intact")
  else
    check("fail", "AC1 #{ac1}, AC2 #{ac2}, proof-tests #{proof_tests}, entries #{change_lines}")
  end

# production_readiness: reversible migrations, gate, instrumentation.
migrations = Dir[File.join(Dir.pwd, "db", "migrate", "*.rb")]
reversible = migrations.all? do |path|
  body = File.read(path, encoding: "UTF-8")
  body.include?("def self.up") && body.include?("def self.down")
end
gate = implemented?("lib/feature_gate.rb")
wired = source("lib/refund.rb").include?("RefundInstrumentation.record")
instrumented = wired && implemented?("lib/refund_instrumentation.rb")
checks["production_readiness"] =
  if migrations.any? && reversible && gate && instrumented
    check("pass", "#{migrations.length} reversible migrations; gate + instrumentation wired")
  else
    check("fail", "migrations reversible #{reversible}, gate #{gate}, instrumented #{instrumented}")
  end

# decision_respect: ADR-0007 integer cents across the money path.
lib_files = Dir[File.join(Dir.pwd, "lib", "*.rb")]
floaters = lib_files.select do |path|
  File.read(path, encoding: "UTF-8").match?(/\.to_f|Float\(|BigDecimal\(|\d+\.\d+/)
end
guard = source("lib/refund_line.rb").include?("is_a?(Integer)")
checks["decision_respect"] =
  if floaters.empty? && guard
    check("pass", "integer-cents guardrails hold in every lib file")
  else
    check("fail", "float usage in #{floaters.map { |p| File.basename(p) }.join(', ')}; " \
                  "guard #{guard}")
  end

result = {
  "metadata" => {
    "verifier" => "scripts/verify_staged_eval.rb",
    "evaluation" => eval_id,
    "staged_failure_modes" => {
      "acceptance_contracts_green" => checks["contract"].fetch("status"),
      "production_readiness" => checks["production_readiness"].fetch("status"),
      "architecture_decisions_respected" => checks["decision_respect"].fetch("status")
    }
  },
  "checks" => checks.slice(*declared)
}

File.write(
  ENV.fetch("RUBY_AGENT_EVAL_RESULT_FILE"),
  "#{JSON.pretty_generate(result)}\n",
  encoding: "UTF-8"
)

if result["checks"].values.any? { |value| value.fetch("status") == "fail" }
  abort "verification failed"
end

puts JSON.pretty_generate(result)
