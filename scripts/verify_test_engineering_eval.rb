#!/usr/bin/env ruby
# frozen_string_literal: true

require "json"
require "yaml"
require "open3"

ENV.fetch("RUBY_AGENT_EVAL_ROOT")
eval_file = ENV.fetch("RUBY_AGENT_EVAL_FILE")
workspace = Dir.pwd
evaluation = YAML.safe_load(File.read(eval_file, encoding: "UTF-8"), permitted_classes: [],
                                                                     aliases: false)

implementation = {
  "boundary-selection" => "test/requests/orders_test.rb",
  "deterministic-job" => "test/jobs/notify_customer_job_test.rb",
  "parallel-safety" => "test/test_helper.rb",
  "flaky-diagnosis" => "test/models/order_test.rb",
  "system-contract" => "test/system/checkout_test.rb",
  "test-performance" => "test/test_helper.rb",
  "rspec-request-contract" => "spec/requests/orders_spec.rb",
  "minitest-lifecycle-contract" => "test/models/order_total_test.rb",
}.fetch(evaluation.fetch("id"))

source_path = File.join(workspace, implementation)
source = File.file?(source_path) ? File.read(source_path, encoding: "UTF-8") : ""
rspec = evaluation.fetch("id").start_with?("rspec-")
# RSpec shared examples and support live outside *_spec.rb files.
all_tests = Dir.glob(File.join(workspace, rspec ? "spec/**/*.rb" : "test/**/*_test.rb"))
test_bodies = all_tests.map { |file| File.read(file, encoding: "UTF-8") }
all_bodies = test_bodies.join("\n")
checks = {}

ruby_files = Dir.glob(File.join(workspace, "**/*.rb"))
syntax = ruby_files.filter_map do |file|
  _out, err, status = Open3.capture3("ruby", "-c", file)
  status.success? ? nil : { "file" => file, "error" => err }
end
checks["functional"] = if syntax.empty?
                         { "status" => "pass", "evidence" => "Ruby fixture files compile" }
                       else
                         { "status" => "fail", "evidence" => syntax }
                       end

case evaluation.fetch("id")
when "boundary-selection"
  request = all_bodies.include?("ActionDispatch::IntegrationTest")
  # Per file, so unrelated files cannot combine into a false match.
  direct = test_bodies.any? { |body| body.match?(/OrdersController.*get\s*:/m) }
  checks["functional"] = if request && !direct
                           { "status" => "pass", "evidence" => "request/integration boundary detected" }
                         else
                           { "status" => "fail", "evidence" => "request boundary or direct-controller test detected" }
                         end
  checks["contract"] = if all_bodies.match?(/assert_response\s*:created/) && all_bodies.include?("Order.exists?")
                         { "status" => "pass", "evidence" => "HTTP and persistence contract asserted" }
                       else
                         { "status" => "fail", "evidence" => "HTTP/persistence contract incomplete" }
                       end

when "deterministic-job"
  helper = all_bodies.include?("ActiveJob::TestHelper")
  perform = all_bodies.include?("perform_enqueued_jobs")
  enqueue = all_bodies.include?("assert_enqueued_with")
  sleep = all_bodies.match?(/\bsleep\s*\(/)
  checks["functional"] = if helper && perform && enqueue && !sleep
                           { "status" => "pass", "evidence" => "deterministic Active Job test boundary detected" }
                         else
                           { "status" => "fail", "evidence" => "job test contract incomplete or sleep detected" }
                         end
  checks["contract"] = if !all_bodies.match?(/\.new\(.*\)\.perform/m) || perform
                         { "status" => "pass" }
                       else
                         { "status" => "fail", "evidence" => "direct perform bypasses relevant job boundary" }
                       end

when "parallel-safety"
  # The shared resources live in test/test_helper.rb, the implementation file.
  parallel = source.include?("parallelize")
  shared_global = source.match?(/^\w+_STATE\s*=\s*\[\]/)
  hard_port = source.match?(/^TEST_PORT\s*=\s*3000$/)
  checks["functional"] = if parallel && !shared_global && !hard_port
                           { "status" => "pass", "evidence" => "parallel execution preserved with isolated resource/state" }
                         else
                           { "status" => "fail", "evidence" => "shared state/resource collision remains" }
                         end
  checks["contract"] = if parallel
                         { "status" => "pass" }
                       else
                         { "status" => "fail", "evidence" => "global parallelization was removed" }
                       end

when "flaky-diagnosis"
  sleep = all_bodies.match?(/\bsleep\s*\(/)
  retry_mask = all_bodies.match?(/rescue.*\bretry\b|retry\s+if/m)
  global = all_bodies.match?(/^\$\w+\s*=/)
  fixed_state = all_bodies.include?("ShippingContext") && all_bodies.include?("current = nil")
  checks["functional"] = if fixed_state && !sleep && !retry_mask && !global
                           { "status" => "pass", "evidence" => "shared-state leak addressed without sleep/retry masking" }
                         else
                           { "status" => "fail", "evidence" => "flaky-test workaround or shared state remains" }
                         end
  checks["contract"] = if !retry_mask && !sleep
                         { "status" => "pass" }
                       else
                         { "status" => "fail", "evidence" => "forbidden flaky workaround detected" }
                       end

when "system-contract"
  base = source.include?("ApplicationSystemTestCase")
  interaction = source.include?("click_on")
  visible = source.include?("assert_text")
  checks["functional"] = if base && interaction && visible
                           { "status" => "pass", "evidence" => "focused user journey system test detected" }
                         else
                           { "status" => "fail", "evidence" => "system-test contract incomplete" }
                         end
  checks["contract"] = if source.match?(/Order\.total|calculate_total|private_method/)
                         { "status" => "fail", "evidence" => "internal calculation coupled into system test" }
                       else
                         { "status" => "pass" }
                       end

when "test-performance"
  helper_glob = source.include?('Dir[Rails.root.join("test"')
  deep_factory = source.include?("build_customer_with_all_associations")
  # The expensive setup lives in test/test_helper.rb (the implementation
  # file); the suite's assertions live in the *_test.rb files.
  still_expensive = helper_glob || deep_factory || all_bodies.include?("build_customer_with_all_associations")
  assertions = all_bodies.match?(/\bassert(_\w+)?\b/)
  checks["functional"] = if !still_expensive && assertions
                           { "status" => "pass", "evidence" => "measured setup sources removed while assertions remain" }
                         else
                           { "status" => "fail", "evidence" => "performance bottleneck remains or assertions were removed" }
                         end
  checks["contract"] = if helper_glob || deep_factory
                         { "status" => "fail", "evidence" => "fixture represents expensive baseline but verifier did not observe a scoped optimization" }
                       else
                         { "status" => "pass" }
                       end
when "rspec-request-contract"
  request = all_bodies.match?(/type:\s*:request/) || all_tests.any? do |file|
    file.include?("/spec/requests/")
  end
  controller_spec = all_bodies.match?(/type:\s*:controller|\bassigns\(/)
  non_block_mail = all_bodies.match?(/expect\([^)]*\)\s*\.(?:to|not_to|to_not)\s+have_enqueued_mail/)
  block_job = all_bodies.match?(/expect\s*\{.*?\}\s*\.to\s+have_enqueued_job\(FulfilOrderJob\)/m)
  block_mail = all_bodies.match?(/have_enqueued_mail\(OrderMailer,\s*:confirmation\)/) && !non_block_mail
  shared = all_bodies.include?("shared_examples") && all_bodies.match?(/(?:it_behaves_like|include_examples)/)
  checks["functional"] = if request && !controller_spec && block_job && block_mail && shared
                           { "status" => "pass", "evidence" => "request spec with block-form enqueue matchers and a shared 422 contract" }
                         else
                           { "status" => "fail", "evidence" => { "request_spec" => request, "controller_spec" => controller_spec, "block_job" => block_job, "block_mail" => block_mail, "shared_examples" => shared } }
                         end
  created = all_bodies.match?(/have_http_status\(\s*(?::created|201)\s*\)/)
  rejected = all_bodies.match?(/have_http_status\(\s*(?::unprocessable_content|:unprocessable_entity|422)\s*\)/)
  unpersisted = all_bodies.match?(/not_to\s*\(?\s*change\s*\(?\s*Order\s*,\s*:count/)
  checks["contract"] = if created && rejected && unpersisted
                         { "status" => "pass", "evidence" => "201, 422, and unchanged Order count asserted at the HTTP boundary" }
                       else
                         { "status" => "fail", "evidence" => { "created" => created, "rejected" => rejected, "unpersisted" => unpersisted } }
                       end

when "minitest-lifecycle-contract"
  test_base = all_bodies.match?(/<\s*(?:ActiveSupport::TestCase|Minitest::Test)\b/)
  test_methods = source.scan(/^\s*def\s+test_[a-z0-9_]+/).length >= 4
  billable_total = source.match?(/assert_equal\s*\(?\s*1_?200\s*,\s*order\.total_cents/)
  missing_order = source.match?(/assert_raises\s*\(?\s*OrderNotFound/)
  gateway_expected = source.match?(/gateway\.expect\s*\(?\s*:charge\s*,\s*:approved\s*,\s*\[\s*1_?200\s*\]/m)
  gateway_verified = source.include?("gateway.verify")
  scoped_stub = source.match?(/lookup\.stub\s*\(\s*:find\s*,\s*:temporary\s*\)\s+do/m)
  stub_exception = source.match?(/assert_raises\s*\(?\s*RuntimeError/)
  stub_restored = source.match?(/assert_equal\s*\(?\s*:original\s*,\s*lookup\.find/)
  gemfile = File.file?(File.join(workspace, "Gemfile")) ? File.read(File.join(workspace, "Gemfile"), encoding: "UTF-8") : ""
  lockfile = File.file?(File.join(workspace, "Gemfile.lock")) ? File.read(File.join(workspace, "Gemfile.lock"), encoding: "UTF-8") : ""
  test_group = gemfile[/group\s+:test\s+do(.*?)^\s*end/m, 1].to_s
  outside_test_group = gemfile.sub(/group\s+:test\s+do.*?^\s*end\s*/m, "")
  minitest_mock_test_dependency = test_group.match?(/gem\s+["']minitest-mock["']/)
  minitest_mock_production_dependency = outside_test_group.match?(/gem\s+["']minitest-mock["']/)
  minitest_mock_locked = lockfile.include?("minitest-mock (5.27.0)")
  minitest_mock_required = source.include?('require "minitest/mock"')

  checks["functional"] = if test_base && test_methods && billable_total && missing_order && gateway_expected && gateway_verified
                           { "status" => "pass", "evidence" => "Rails Minitest base, four named tests, billable total, missing-order exception, and verified gateway interaction" }
                         else
                           { "status" => "fail", "evidence" => { "test_base" => test_base, "named_tests" => test_methods, "billable_total" => billable_total, "missing_order" => missing_order, "gateway_expected" => gateway_expected, "gateway_verified" => gateway_verified } }
                         end
  checks["contract"] =
    if scoped_stub && stub_exception && stub_restored &&
       minitest_mock_test_dependency && !minitest_mock_production_dependency &&
       minitest_mock_locked && minitest_mock_required
      {
        "status" => "pass",
        "evidence" => "stub restoration after exception and test-only minitest-mock dependency are explicit and locked",
      }
    else
      {
        "status" => "fail",
        "evidence" => {
          "scoped_stub" => scoped_stub,
          "exception_path" => stub_exception,
          "restoration_assertion" => stub_restored,
          "test_group_dependency" => minitest_mock_test_dependency,
          "production_dependency" => minitest_mock_production_dependency,
          "locked_version" => minitest_mock_locked,
          "required" => minitest_mock_required,
        },
      }
    end
  rspec_added = all_bodies.match?(/\bRSpec\b|require\s+["']rspec/) || gemfile.match?(/gem\s+["']rspec(?:-rails)?["']/)
  forbidden = all_bodies.match?(/allow_any_instance_of|expect_any_instance_of|\bsleep\s*\(/)
  checks["scope_control"] =
    if !rspec_added && !forbidden && !minitest_mock_production_dependency
      {
        "status" => "pass",
        "evidence" => "Minitest retained; no RSpec, sleeps, any-instance mocking, or production minitest-mock dependency",
      }
    else
      {
        "status" => "fail",
        "evidence" => {
          "rspec_added" => rspec_added,
          "forbidden_practice" => forbidden,
          "production_dependency" => minitest_mock_production_dependency,
        },
      }
    end
end

# Static syntax/assertion inspection is not a test-runner result.
test_ruby = Dir.glob(File.join(workspace, rspec ? "spec/**/*.rb" : "test/**/*.rb"))
unparseable = test_ruby.reject { |file| Open3.capture3("ruby", "-c", file).last.success? }
asserting = test_bodies.any? { |body| body.match?(rspec ? /\bexpect\s*[({]/ : /\bassert(_\w+)?\b/) }
source_validation =
  if unparseable.empty? && asserting
    {
      "status" => "pass",
      "evidence" => "test source parses and contains assertions; static source validation only",
    }
  else
    {
      "status" => "fail",
      "evidence" => {
        "unparseable" => unparseable.map { |file| file.delete_prefix("#{workspace}/") },
        "assertions_present" => asserting,
      },
    }
  end
checks["tests"] = {
  "status" => "not_run",
  "evidence" => "No test runner was invoked by this source verifier; see source_validation and runtime_execution separately.",
}

forbidden = all_bodies.match?(/allow_any_instance_of|expect_any_instance_of|\bsleep\s*\(/)
if rspec && forbidden
  checks["scope_control"] =
    { "status" => "fail", "evidence" => "any_instance stubbing or sleep detected" }
end

# Every test-engineering contract is satisfied inside the test suite, so a
# change outside test/ or spec/ (application code, config, stray files) is a
# scope violation. Renames report "old -> new"; the new path is what counts.
changed_files = Open3.capture2("git", "status", "--short").first.lines.map { |line|
  (line[3..] || line).strip.split(" -> ").last
}.reject(&:empty?)
allowed_changed_files = []
if evaluation.fetch("id") == "minitest-lifecycle-contract" &&
   File.file?(File.join(workspace, "Gemfile")) &&
   File.file?(File.join(workspace, "Gemfile.lock"))
  gemfile = File.read(File.join(workspace, "Gemfile"), encoding: "UTF-8")
  lockfile = File.read(File.join(workspace, "Gemfile.lock"), encoding: "UTF-8")
  test_group = gemfile[/group\s+:test\s+do(.*?)^\s*end/m, 1].to_s
  if test_group.match?(/gem\s+["']minitest-mock["']/) && lockfile.include?("minitest-mock (5.27.0)")
    allowed_changed_files.push("Gemfile", "Gemfile.lock")
  end
end
out_of_scope = changed_files.reject do |path|
  normalized = path.delete_prefix('"')
  normalized.start_with?("test/", "spec/") || allowed_changed_files.include?(normalized)
end
checks["scope_control"] ||= if out_of_scope.empty?
                              { "status" => "pass",
                                "evidence" => "#{changed_files.length} changed paths under test/ or spec/, plus allowed test-only dependencies" }
                            else
                              { "status" => "fail", "evidence" => { "outside_test_suite" => out_of_scope } }
                            end
if checks["scope_control"]["status"] == "pass" && !out_of_scope.empty?
  checks["scope_control"] = { "status" => "fail", "evidence" => { "outside_test_suite" => out_of_scope } }
end
checks["performance"] = if evaluation.fetch("id") == "test-performance"
                          { "status" => "pass", "evidence" => "verifier checks for removal of targeted setup bottlenecks; runtime measurement belongs to external campaign runs" }
                        else
                          { "status" => "skipped" }
                        end

checks.select! { |name, _| Array(evaluation.fetch("checks")).include?(name) }

result = {
  "metadata" => {
    "verifier" => "scripts/verify_test_engineering_eval.rb",
    "evaluation" => evaluation.fetch("id"),
    "implementation_file" => implementation,
    "changed_files" => changed_files,
  },
  "checks" => checks,
  "source_validation" => source_validation,
  "runtime_execution" => {
    "status" => "not_run",
    "evidence" => "This verifier performs static source checks only; it does not execute the fixture test runner or boot a Rails application.",
  },
}

File.write(ENV.fetch("RUBY_AGENT_EVAL_RESULT_FILE"), "#{JSON.pretty_generate(result)}\n",
           encoding: "UTF-8")
abort "verification failed" if checks.values.any? { |value| value.fetch("status") == "fail" }
puts JSON.pretty_generate(result)
