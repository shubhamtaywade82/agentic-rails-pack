# frozen_string_literal: true

require "fileutils"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"
require "yaml"

# Builds local planning trackers in temporary directories and runs the
# planning-tracker script against them.
module PlanningTrackerFixture
  TRACKER = File.join(ROOT_DIR, "skills", "planning-tracker", "scripts", "tracker.rb")

  def write_item(dir, id, slug, **fields)
    front = { "id" => id, "title" => slug.tr("-", " "), "kind" => "decision", "status" => "open" }
            .merge(fields.transform_keys(&:to_s))
    path = File.join(dir, format("%<id>04d-%<slug>s.md", id:, slug:))
    File.write(path, "#{front.to_yaml}---\n\nBody\n", encoding: "UTF-8")
  end

  BROKEN_ITEM_ERRORS = ["blocking cycle: 6 -> 7 -> 6", "kind must be one of", "missing item 42",
                        "missing item 99"].freeze

  # Two items that block each other, and one with a bad kind and missing links.
  def write_broken_items(dir)
    write_item(dir, 6, "loop-a", blocked_by: [7])
    write_item(dir, 7, "loop-b", blocked_by: [6])
    write_item(dir, 8, "bad-item", kind: "task", parent: 99, blocked_by: [42])
  end

  def tracker(dir, *)
    Open3.capture3(RbConfig.ruby, TRACKER, *, "--root", dir, chdir: ROOT_DIR)
  end

  # A map with a closed decision, an open decision it unblocks, a decision
  # blocked by that, and a claimed decision.
  def with_refund_map
    Dir.mktmpdir("planning-tracker") do |dir|
      write_item(dir, 1, "refunds-map", kind: "map")
      write_item(dir, 2, "tax-split", parent: 1, status: "closed")
      write_item(dir, 3, "ledger-entry", parent: 1, blocked_by: [2])
      write_item(dir, 4, "export-format", parent: 1, blocked_by: [3])
      write_item(dir, 5, "provider-api", parent: 1, assignee: "session-a")
      File.write(File.join(dir, "README.md"), "# Planning\n", encoding: "UTF-8")
      yield(dir)
    end
  end
end

RSpec.describe("PlanningLayerSystem") do
  include PlanningTrackerFixture

  let(:skills) do
    %w[planning-tracker planning-interview planning-spec planning-tickets
       planning-wayfinder]
  end
  let(:evaluations) do
    {
      "planning-spec" => "evals/agent-workflow/planning-spec-contract.yml",
      "planning-tickets" => "evals/agent-workflow/planning-tickets-contract.yml",
      "planning-wayfinder" => "evals/agent-workflow/planning-wayfinder-contract.yml",
    }
  end

  def read(relative)
    File.read(File.join(ROOT_DIR, relative), encoding: "UTF-8")
  end

  def manifest
    YAML.safe_load(read("skill-manifest.yml"), permitted_classes: [], aliases: false)
  end

  it "skills are registered routed and credited" do
    skills_from_manifest = manifest.fetch("skills")
    routing = read("router/ROUTING.md")

    skills.each do |name|
      expect(skills_from_manifest.fetch(name).fetch("family")).to(eq("planning"), name)
      expect(routing).to(include("| #{name} |"), name)
      expect(read("skills/#{name}/SKILL.md")).to(
        include("MIT License, Copyright (c) 2026 Matt Pocock"), name
      )
    end
  end

  it "evaluations are registered and static only" do
    evaluations_from_manifest = manifest.fetch("evaluations")

    evaluations.each do |name, path|
      expect(evaluations_from_manifest.fetch(name).fetch("paths")).to(eq([path]))
      expect(YAML.safe_load(read(path)).fetch("coverage")).to(eq("static-only"), path)
    end
  end

  it "routing cases cover the planning boundaries" do
    cases = YAML.safe_load(read("router/ROUTING_CASES.yml")).fetch("cases").to_h do |c|
      [c.fetch("id"), c]
    end
    primaries = %w[spec-then-tickets-not-wayfinder multi-session-effort-needs-a-map].map do |id|
      cases.fetch(id).fetch("primary_skills")
    end

    expect(primaries).to(eq([["planning-spec"], ["planning-wayfinder"]]))
  end

  it "frontier skips closed blocked claimed and map items" do
    with_refund_map do |dir|
      stdout, stderr, status = tracker(dir, "frontier", "--json")

      expect(status).to(be_success, stderr)
      expect(JSON.parse(stdout).map { |item| item.fetch("id") }).to(eq([3]))
    end
  end

  it "frontier can include claimed items and filter by parent" do
    with_refund_map do |dir|
      stdout, _stderr, _status = tracker(dir, "frontier", "--parent", "1", "--include-claimed",
                                         "--json")

      expect(JSON.parse(stdout).map { |item| item.fetch("id") }).to(eq([3, 5]))
    end
  end

  it "validate passes and next id follows the highest id" do
    with_refund_map do |dir|
      validate_out, validate_err, validate_status = tracker(dir, "validate")
      next_out, = tracker(dir, "next-id")

      expect(validate_status).to(be_success, validate_err)
      expect(validate_out).to(include("Tracker valid: 5 items"))
      expect(next_out.strip).to(eq("0006"))
    end
  end

  it "validate rejects cycles missing links and bad fields" do
    with_refund_map do |dir|
      write_broken_items(dir)
      _stdout, stderr, status = tracker(dir, "validate")

      expect(status.exitstatus).to(eq(1))
      PlanningTrackerFixture::BROKEN_ITEM_ERRORS.each { |error| expect(stderr).to(include(error)) }
    end
  end

  it "validate rejects an id that does not match its file name" do
    with_refund_map do |dir|
      File.write(File.join(dir, "0009-mismatch.md"),
                 "---\nid: 10\ntitle: x\nkind: ticket\nstatus: open\n---\n")
      _stdout, stderr, status = tracker(dir, "validate")

      expect(status).not_to(be_success)
      expect(stderr).to(include("id 10 does not match file number 9"))
    end
  end

  it "validator executes this system test" do
    expect(read("bin/validate")).to(include("test/planning_layer_system_test.rb"))
  end

  it "planning spec names the regression surface" do
    text = read("skills/planning-spec/SKILL.md")

    expect(text).to(include("**Name the regression surface.**"))
    expect(text).to(include("regression surface"))
    expect(text).to(include("Never mark a touched boundary's dependents as safe"))
  end

  it "planning skills yield to ai kit when present" do
    %w[planning-spec planning-tickets planning-tracker].each do |name|
      text = read("skills/#{name}/SKILL.md")

      expect(text).to(include(".ai-kit/"), "#{name} must detect .ai-kit/")
      expect(text).to(include("agentic-sdlc-kit"), "#{name} must yield to agentic-sdlc-kit")
    end
  end
end
