#!/usr/bin/env ruby
# frozen_string_literal: true

# Framework-independent verification for architecture profile discovery.
# This deliberately does not add or invoke RSpec/Minitest coverage.

require "fileutils"
require "tmpdir"
require_relative "../lib/ruby_agent_skills/architecture_profile"

ROOT = File.expand_path("..", __dir__).freeze

class VerificationFailure < StandardError; end

def assert(checks, name, condition, detail = nil)
  message = detail ? "#{name} — #{detail}" : name
  raise(VerificationFailure, "FAIL: #{message}") unless condition

  checks << name
end

def make_rails_app(root)
  FileUtils.mkdir_p(File.join(root, "config"))
  File.write(File.join(root, "Gemfile"), "source 'https://rubygems.org'\ngem 'rails'\n")
  File.write(
    File.join(root, "config/application.rb"),
    "module Fixture; class Application < Rails::Application; end; end\n",
  )
end

def architecture_report(root)
  RubyAgentSkills::ArchitectureProfile.call(root, pack_root: ROOT)
end

def verify_non_rails(workspace, checks)
  root = File.join(workspace, "non-rails")
  FileUtils.mkdir_p(root)
  result = architecture_report(root)
  assert(checks, "non-Rails repository is not classified as Rails",
         result.dig("profile_selection", "status") == "not_rails_application")
end

def verify_vanilla_fallback(workspace, checks)
  root = File.join(workspace, "vanilla")
  make_rails_app(root)
  result = architecture_report(root)
  selected = result.dig("profile_selection", "base_profile", "id")
  assert(checks, "unclassified Rails app receives provisional vanilla fallback",
         result.dig("profile_selection", "status") == "provisional" &&
           selected == "vanilla-rails-monolith")
end

def verify_layered_archspec(workspace, checks)
  root = File.join(workspace, "layered")
  make_rails_app(root)
  File.write(File.join(root, "Archspec.rb"), <<~RUBY)
    architecture :rails
    component :controllers, in: "app/controllers/**/*.rb"
    component :models, in: "app/models/**/*.rb"
    component :queries, in: "app/queries/**/*.rb"
    component :services, in: "app/services/**/*.rb"
    models.cannot_use :controllers, :services
  RUBY
  result = architecture_report(root)
  assert(checks, "ArchSpec layer constraints resolve layered profile",
         result.dig("profile_selection", "base_profile", "id") == "layered-rails-application")
end

def create_package_manifests(root)
  %w[billing catalog].each do |name|
    package = File.join(root, "packages", name)
    FileUtils.mkdir_p(package)
    File.write(File.join(package, "package.yml"), "enforce_dependencies: strict\n")
  end
end

def verify_packwerk_profile(workspace, checks)
  root = File.join(workspace, "modular")
  make_rails_app(root)
  File.write(File.join(root, "packwerk.yml"), "package_paths:\n  - packages/*\n")
  create_package_manifests(root)
  result = architecture_report(root)
  assert(checks, "Packwerk and multiple manifests resolve modular monolith",
         result.dig("profile_selection", "base_profile", "id") == "modular-monolith")
end

def verify_unconfigured_packages(workspace, checks)
  root = File.join(workspace, "unconfigured-packages")
  make_rails_app(root)
  create_package_manifests(root)
  result = architecture_report(root)
  selected = result.dig("profile_selection", "base_profile", "id")
  assert(checks, "package manifests without Packwerk do not imply modular monolith",
         result.dig("profile_selection", "status") == "provisional" &&
           selected == "vanilla-rails-monolith")
end

def verify_isolated_engine_candidate(workspace, checks)
  root = create_isolated_engines_fixture(workspace)
  selection = architecture_report(root).fetch("profile_selection")
  assert(checks, "isolated engines remain a candidate without package ownership evidence",
         isolated_engine_selection?(selection))
end

def create_isolated_engines_fixture(workspace)
  root = File.join(workspace, "isolated-engines")
  make_rails_app(root)
  %w[billing catalog].each { |name| write_isolated_engine(root, name) }
  root
end

def write_isolated_engine(root, name)
  engine = File.join(root, "engines", name, "lib", name)
  FileUtils.mkdir_p(engine)
  namespace = name.capitalize
  File.write(
    File.join(engine, "engine.rb"),
    "module #{namespace}; class Engine < Rails::Engine; isolate_namespace #{namespace}; end; end\n",
  )
end

def isolated_engine_selection?(selection)
  candidate = selection.fetch("candidate_profiles").any? do |item|
    item["id"] == "modular-monolith" && item["kind"] == "base_candidate" &&
      item["confidence"] == "medium"
  end
  selection["status"] == "provisional" &&
    selection.dig("base_profile", "id") == "vanilla-rails-monolith" &&
    candidate
end

def verify_incomplete_archspec(workspace, checks)
  root = File.join(workspace, "incomplete-layers")
  make_rails_app(root)
  File.write(File.join(root, "Archspec.rb"), <<~RUBY)
    architecture :rails
    component :models, in: "app/models/**/*.rb"
  RUBY
  result = architecture_report(root)
  assert(checks, "ArchSpec without dependency constraints is not layered",
         result.dig("profile_selection", "status") == "provisional")
end

def verify_ambiguous_apps(workspace, checks)
  root = File.join(workspace, "distributed")
  make_rails_app(root)
  make_rails_app(File.join(root, "services", "billing"))
  result = architecture_report(root)
  assert(checks, "multiple Rails app roots remain ambiguous without declaration",
         result.dig("profile_selection", "status") == "ambiguous" &&
           result.dig("profile_selection", "base_profile").nil?)
end

def verify_declared_overlay(workspace, checks)
  root = create_declared_overlay_fixture(workspace)
  verify_declared_overlay_result(architecture_report(root), checks)
end

def create_declared_overlay_fixture(workspace)
  root = File.join(workspace, "declared")
  make_rails_app(root)
  api_root = File.join(root, "app/controllers/api")
  FileUtils.mkdir_p(api_root)
  File.write(File.join(api_root, "health_controller.rb"), "class HealthController; end\\n")
  File.write(File.join(root, ".rails-architecture.yml"), <<~YAML)
    schema_version: 1
    base_profile: vanilla-rails-monolith
    overlays:
      - rails-api-integration-platform
    rationale: The API has supported external consumers and a stable contract.
  YAML
  root
end

def verify_declared_overlay_result(result, checks)
  selected_overlays = result.dig("profile_selection", "overlays").map { |item| item["id"] }
  assert(checks, "explicit profile and API overlay are respected",
         result.dig("profile_selection", "status") == "declared" &&
           selected_overlays == ["rails-api-integration-platform"])
  assert(checks, "overlay promotes API compatibility to required",
         effective_required?(result, "RA-013"))
  assert(checks, "enforcement remains not_assessed until consumer controls run",
         result.fetch("enforcement_plan").all? { |entry| entry["outcome"] == "not_assessed" })
end

def effective_required?(result, rule_id)
  result.fetch("effective_standards").any? do |rule|
    rule["id"] == rule_id && rule["requirement"] == "required"
  end
end

def verify_matching_declaration(workspace, checks)
  root = File.join(workspace, "matching-declaration")
  make_rails_app(root)
  File.write(File.join(root, "Archspec.rb"), "architecture :vanilla_rails\n")
  File.write(File.join(root, ".rails-architecture.yml"), <<~YAML)
    schema_version: 1
    base_profile: vanilla-rails-monolith
    rationale: The application follows conventional Rails structure.
  YAML
  result = architecture_report(root)
  assert(checks, "matching explicit and ArchSpec profiles are not a conflict",
         result.dig("profile_selection", "status") == "declared" &&
           result.dig("profile_selection", "conflicts").empty?)
end

def verify_declared_conflict(workspace, checks)
  root = File.join(workspace, "conflicting-declaration")
  make_rails_app(root)
  File.write(File.join(root, "packwerk.yml"), "package_paths:\n  - packages/*\n")
  create_package_manifests(root)
  File.write(File.join(root, ".rails-architecture.yml"), <<~YAML)
    schema_version: 1
    base_profile: layered-rails-application
    rationale: Domain packages remain inside the layered monolith.
  YAML
  result = architecture_report(root)
  assert(checks, "weaker explicit profile conflicts with stronger Packwerk evidence",
         result.dig("profile_selection", "status") == "declared_conflict" &&
           result.dig("profile_selection", "conflicts").any?)
end

def verify_invalid_declaration(workspace, checks)
  root = File.join(workspace, "invalid")
  make_rails_app(root)
  File.write(File.join(root, ".rails-architecture.yml"), <<~YAML)
    schema_version: 1
    base_profile: imaginary-profile
    rationale: Invalid profile test.
  YAML
  result = architecture_report(root)
  assert(checks, "invalid explicit declaration fails closed",
         result.dig("profile_selection", "status") == "invalid_declaration")
end

def verify_null_overlays(workspace, checks)
  root = File.join(workspace, "null-overlay")
  make_rails_app(root)
  File.write(File.join(root, ".rails-architecture.yml"), <<~YAML)
    schema_version: 1
    base_profile: vanilla-rails-monolith
    overlays: null
    rationale: An explicit null overlay list must not be treated as omitted.
  YAML
  result = architecture_report(root)
  assert(checks, "explicit null overlays are rejected",
         result.dig("profile_selection", "status") == "invalid_declaration")
end

def verify_signed_webhook_overlay(workspace, checks)
  root = File.join(workspace, "webhook")
  make_rails_app(root)
  controller = File.join(root, "app/controllers/webhooks")
  FileUtils.mkdir_p(controller)
  File.write(File.join(controller, "provider_controller.rb"), "def verify_signature(payload); end\n")
  result = architecture_report(root)
  selected = result.dig("profile_selection", "overlays").any? do |item|
    item["id"] == "rails-api-integration-platform" && item["confidence"] == "high"
  end
  assert(checks, "signed webhook evidence selects integration overlay", selected)
end

def verify_api_candidate(workspace, checks)
  root = create_api_candidate_fixture(workspace)
  verify_api_candidate_result(architecture_report(root), checks)
end

def create_api_candidate_fixture(workspace)
  root = File.join(workspace, "api-candidate")
  make_rails_app(root)
  controllers = File.join(root, "app/controllers/api")
  FileUtils.mkdir_p(controllers)
  File.write(File.join(controllers, "health_controller.rb"), "class HealthController; end\\n")
  File.write(File.join(root, "openapi.yml"), "openapi: 3.1.0\\n")
  root
end

def verify_api_candidate_result(result, checks)
  candidates = result.dig("profile_selection", "candidate_profiles")
  candidate = candidates.any? do |item|
    item["id"] == "rails-api-integration-platform" && item["kind"] == "overlay_candidate"
  end
  overlays = result.dig("profile_selection", "overlays")
  assert(checks, "API route/schema evidence remains a candidate pending confirmation",
         candidate && overlays.empty?)
end

def verify_external_declaration_symlink(workspace, checks)
  root = File.join(workspace, "symlink-declaration")
  make_rails_app(root)
  external = File.join(workspace, "external-architecture.yml")
  File.write(external, "schema_version: 1\\nbase_profile: vanilla-rails-monolith\\nrationale: external\\n")
  File.symlink(external, File.join(root, ".rails-architecture.yml"))
  result = architecture_report(root)
  assert(checks, "declaration symlink outside repository is rejected",
         result.dig("profile_selection", "status") == "discovery_error")
end

def verify_catalogs(checks)
  result = RubyAgentSkills::ArchitectureProfile.validate_catalogs(ROOT)
  assert(checks, "architecture catalogs validate", result["status"] == "passed",
         result["errors"].join("; "))
end

checks = []
verify_catalogs(checks)

Dir.mktmpdir("rails-architecture-profile-") do |workspace|
  verify_non_rails(workspace, checks)
  verify_vanilla_fallback(workspace, checks)
  verify_layered_archspec(workspace, checks)
  verify_packwerk_profile(workspace, checks)
  verify_unconfigured_packages(workspace, checks)
  verify_incomplete_archspec(workspace, checks)
  verify_isolated_engine_candidate(workspace, checks)
  verify_ambiguous_apps(workspace, checks)
  verify_declared_overlay(workspace, checks)
  verify_matching_declaration(workspace, checks)
  verify_declared_conflict(workspace, checks)
  verify_invalid_declaration(workspace, checks)
  verify_null_overlays(workspace, checks)
  verify_signed_webhook_overlay(workspace, checks)
  verify_api_candidate(workspace, checks)
  verify_external_declaration_symlink(workspace, checks)
end

puts("Architecture profile verification passed (#{checks.length} checks).")
