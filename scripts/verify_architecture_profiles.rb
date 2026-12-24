#!/usr/bin/env ruby
# frozen_string_literal: true

# Focused, framework-independent contract checks for architecture profile
# discovery. This deliberately does not add or invoke RSpec/Minitest coverage.

require "fileutils"
require "tmpdir"
require_relative "../lib/ruby_agent_skills/architecture_profile"

ROOT = File.expand_path("..", __dir__)
CHECKS = []

def assert(name, condition, detail = nil)
  raise "FAIL: #{name}#{detail ? " — #{detail}" : ""}" unless condition

  CHECKS << name
end

def make_rails_app(root)
  FileUtils.mkdir_p(File.join(root, "config"))
  File.write(File.join(root, "Gemfile"), "source 'https://rubygems.org'\ngem 'rails'\n")
  File.write(
    File.join(root, "config/application.rb"),
    "module Fixture; class Application < Rails::Application; end; end\n",
  )
end

def report(root)
  RubyAgentSkills::ArchitectureProfile.call(root, pack_root: ROOT)
end

catalogs = RubyAgentSkills::ArchitectureProfile.validate_catalogs(ROOT)
assert("catalogs validate", catalogs["status"] == "passed", catalogs["errors"].join("; "))

Dir.mktmpdir("rails-architecture-profile-") do |workspace|
  non_rails = File.join(workspace, "non-rails")
  FileUtils.mkdir_p(non_rails)
  non_rails_report = report(non_rails)
  assert("non-Rails repository is not classified as Rails",
         non_rails_report.dig("profile_selection", "status") == "not_rails_application")

  vanilla = File.join(workspace, "vanilla")
  make_rails_app(vanilla)
  vanilla_report = report(vanilla)
  assert("unclassified Rails app receives provisional vanilla fallback",
         vanilla_report.dig("profile_selection", "status") == "provisional" &&
           vanilla_report.dig("profile_selection", "base_profile", "id") == "vanilla-rails-monolith")

  layered = File.join(workspace, "layered")
  make_rails_app(layered)
  File.write(
    File.join(layered, "Archspec.rb"),
    <<~RUBY,
      architecture :rails
      component :controllers, in: "app/controllers/**/*.rb"
      component :models, in: "app/models/**/*.rb"
      component :queries, in: "app/queries/**/*.rb"
      component :services, in: "app/services/**/*.rb"
      models.cannot_use :controllers, :services
    RUBY
  )
  layered_report = report(layered)
  assert("ArchSpec layer constraints resolve layered profile",
         layered_report.dig("profile_selection", "base_profile", "id") == "layered-rails-application")

  modular = File.join(workspace, "modular")
  make_rails_app(modular)
  File.write(File.join(modular, "packwerk.yml"), "package_paths:\n  - packages/*\n")
  %w[billing catalog].each do |name|
    package = File.join(modular, "packages", name)
    FileUtils.mkdir_p(package)
    File.write(File.join(package, "package.yml"), "enforce_dependencies: strict\n")
  end
  modular_report = report(modular)
  assert("Packwerk plus multiple package manifests resolve modular monolith",
         modular_report.dig("profile_selection", "base_profile", "id") == "modular-monolith")

  unconfigured_packages = File.join(workspace, "unconfigured-packages")
  make_rails_app(unconfigured_packages)
  %w[billing catalog].each do |name|
    package = File.join(unconfigured_packages, "packages", name)
    FileUtils.mkdir_p(package)
    File.write(File.join(package, "package.yml"), "enforce_dependencies: strict\n")
  end
  unconfigured_report = report(unconfigured_packages)
  assert("package manifests without packwerk do not imply modular monolith",
         unconfigured_report.dig("profile_selection", "status") == "provisional" &&
           unconfigured_report.dig("profile_selection", "base_profile", "id") == "vanilla-rails-monolith")

  incomplete_layers = File.join(workspace, "incomplete-layers")
  make_rails_app(incomplete_layers)
  File.write(File.join(incomplete_layers, "Archspec.rb"), <<~RUBY)
    architecture :rails
    component :models, in: "app/models/**/*.rb"
  RUBY
  incomplete_report = report(incomplete_layers)
  assert("ArchSpec architecture without explicit dependency constraints is not layered",
         incomplete_report.dig("profile_selection", "status") == "provisional")

  distributed = File.join(workspace, "distributed")
  make_rails_app(distributed)
  make_rails_app(File.join(distributed, "services", "billing"))
  distributed_report = report(distributed)
  assert("multiple Rails app roots remain ambiguous without declaration",
         distributed_report.dig("profile_selection", "status") == "ambiguous" &&
           distributed_report.dig("profile_selection", "base_profile").nil?)

  declared = File.join(workspace, "declared")
  make_rails_app(declared)
  declared_controllers = File.join(declared, "app/controllers/api")
  FileUtils.mkdir_p(declared_controllers)
  File.write(File.join(declared_controllers, "health_controller.rb"), "class HealthController; end\n")
  File.write(File.join(declared, ".rails-architecture.yml"), <<~YAML)
    schema_version: 1
    base_profile: vanilla-rails-monolith
    overlays:
      - rails-api-integration-platform
    rationale: The API has supported external consumers and a stable contract.
  YAML
  declared_report = report(declared)
  assert("explicit profile and API overlay are respected",
         declared_report.dig("profile_selection", "status") == "declared" &&
           declared_report.dig("profile_selection", "overlays").map { |item| item["id"] } ==
             ["rails-api-integration-platform"])
  assert("overlay promotes API compatibility to required",
         declared_report.fetch("effective_standards").any? do |rule|
           rule["id"] == "RA-013" && rule["requirement"] == "required"
         end)
  assert("enforcement remains unassessed until consumer controls actually run",
         declared_report.fetch("enforcement_plan").all? { |entry| entry["outcome"] == "not_assessed" })

  matching_declaration = File.join(workspace, "matching-declaration")
  make_rails_app(matching_declaration)
  File.write(File.join(matching_declaration, "Archspec.rb"), "architecture :vanilla_rails\n")
  File.write(File.join(matching_declaration, ".rails-architecture.yml"), <<~YAML)
    schema_version: 1
    base_profile: vanilla-rails-monolith
    rationale: The application follows conventional Rails structure.
  YAML
  matching_report = report(matching_declaration)
  assert("matching explicit and ArchSpec profiles are not a conflict",
         matching_report.dig("profile_selection", "status") == "declared" &&
           matching_report.dig("profile_selection", "conflicts").empty?)

  conflicting_declaration = File.join(workspace, "conflicting-declaration")
  make_rails_app(conflicting_declaration)
  File.write(File.join(conflicting_declaration, "packwerk.yml"), "package_paths:\n  - packages/*\n")
  %w[billing catalog].each do |name|
    package = File.join(conflicting_declaration, "packages", name)
    FileUtils.mkdir_p(package)
    File.write(File.join(package, "package.yml"), "enforce_dependencies: strict\n")
  end
  File.write(File.join(conflicting_declaration, ".rails-architecture.yml"), <<~YAML)
    schema_version: 1
    base_profile: layered-rails-application
    rationale: The project intends to keep domain packages inside the layered monolith.
  YAML
  conflict_report = report(conflicting_declaration)
  assert("weaker explicit profile conflicts with stronger Packwerk evidence",
         conflict_report.dig("profile_selection", "status") == "declared_conflict" &&
           conflict_report.dig("profile_selection", "conflicts").any?)

  invalid = File.join(workspace, "invalid")
  make_rails_app(invalid)
  File.write(File.join(invalid, ".rails-architecture.yml"), <<~YAML)
    schema_version: 1
    base_profile: imaginary-profile
    rationale: Invalid profile test.
  YAML
  invalid_report = report(invalid)
  assert("invalid explicit declaration fails closed",
         invalid_report.dig("profile_selection", "status") == "invalid_declaration")

  null_overlay = File.join(workspace, "null-overlay")
  make_rails_app(null_overlay)
  File.write(File.join(null_overlay, ".rails-architecture.yml"), <<~YAML)
    schema_version: 1
    base_profile: vanilla-rails-monolith
    overlays: null
    rationale: An explicit null overlay list must not be treated as an omitted list.
  YAML
  null_overlay_report = report(null_overlay)
  assert("explicit null overlays are rejected",
         null_overlay_report.dig("profile_selection", "status") == "invalid_declaration")

  webhook = File.join(workspace, "webhook")
  make_rails_app(webhook)
  controller = File.join(webhook, "app/controllers/webhooks")
  FileUtils.mkdir_p(controller)
  File.write(File.join(controller, "provider_controller.rb"), "def verify_signature(payload); end\n")
  webhook_report = report(webhook)
  assert("signed webhook evidence selects integration overlay",
         webhook_report.dig("profile_selection", "overlays").any? do |item|
           item["id"] == "rails-api-integration-platform" && item["confidence"] == "high"
         end)

  api_candidate = File.join(workspace, "api-candidate")
  make_rails_app(api_candidate)
  api_controllers = File.join(api_candidate, "app/controllers/api")
  FileUtils.mkdir_p(api_controllers)
  File.write(File.join(api_controllers, "health_controller.rb"), "class HealthController; end\n")
  File.write(File.join(api_candidate, "openapi.yml"), "openapi: 3.1.0\n")
  candidate_report = report(api_candidate)
  assert("API route/schema evidence remains a candidate pending consumer confirmation",
         candidate_report.dig("profile_selection", "candidate_profiles").any? do |item|
           item["id"] == "rails-api-integration-platform" &&
             item["kind"] == "overlay_candidate"
         end &&
           candidate_report.dig("profile_selection", "overlays").empty?)
end

puts "Architecture profile verification passed (#{CHECKS.length} checks)."
