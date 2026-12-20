# frozen_string_literal: true

require "yaml"

RSpec.describe("ChangeReviewSystem") do
  let(:evaluation) { "evals/agent-workflow/change-review-contract.yml" }
  let(:smell_not_finding_evaluation) { "evals/agent-workflow/change-review-smell-not-finding.yml" }

  # Text each file must carry: the two-axis contract and the disciplines
  # folded into the skills that already own them.
  let(:required_text) do
    {
      "router/ROUTING.md" => [
        "| Branch/PR/diff review for standards and spec fidelity | change-review |",
        "### Change review",
      ],
      "skills/change-review/SKILL.md" => [
        "**Standards**", "**Spec**", "git rev-parse", "main...HEAD", "no spec available",
        "Never merge or re-rank findings across axes",
        "Never report a smell as a violation",
        "Never claim a test, linter, or CI run passed unless its output was observed"
      ],
      "skills/change-review/references/smell-baseline.md" => ["The repository overrides."],
      "skills/ruby-debugging/SKILL.md" => ["**The feedback loop is the work.**", "**red-capable**",
                                           "[DEBUG-a4f2]"],
      "skills/ruby-tdd-refactoring/SKILL.md" => ["## Test seams", "vertical slices"],
      "skills/ruby-tdd-refactoring/references/test-quality.md" => ["## Tautological tests"],
      "skills/ruby-domain-modeling/SKILL.md" => ["## Domain language and decisions"],
      "skills/ruby-domain-modeling/references/context-and-adrs.md" => [
        "## What qualifies as a decision record",
      ],
      "skills/ruby-api-design/SKILL.md" => ["**Deletion test**"],
      "skills/ruby-api-design/references/deep-modules.md" => ["## Dependency categories"],
      "skills/agent-workflow/SKILL.md" => ["## Implementation loop"],
      "bin/validate" => ["test/change_review_system_test.rb"],
    }.freeze
  end

  let(:adapted_skills) do
    %w[
      change-review ruby-debugging ruby-tdd-refactoring
      ruby-domain-modeling ruby-api-design agent-workflow
    ].freeze
  end

  let(:credit) do
    ["https://github.com/mattpocock/skills",
     "MIT License, Copyright (c) 2026 Matt Pocock"].freeze
  end

  def read(relative)
    File.read(File.join(ROOT_DIR, relative), encoding: "UTF-8")
  end

  def load_yaml(relative)
    YAML.safe_load(read(relative), permitted_classes: [], aliases: false)
  end

  it "change review is registered with non-colliding triggers" do
    manifest = load_yaml("skill-manifest.yml")
    skill = manifest.fetch("skills").fetch("change-review")

    expect(skill.fetch("path")).to(eq("skills/change-review/SKILL.md"))
    expect(skill.fetch("triggers")).not_to(
      include("code review"),
      "code review already belongs to ruby-clean-code",
    )
    expect(manifest.fetch("evaluations").fetch("change-review").fetch("paths"))
      .to(eq([evaluation, smell_not_finding_evaluation]))
  end

  it "routing cases separate change review from minimality review" do
    by_id = load_yaml("router/ROUTING_CASES.yml").fetch("cases").to_h do |entry|
      [entry.fetch("id"), entry]
    end
    primaries = %w[branch-review-standards-and-spec diff-simplification-review].map do |id|
      by_id.fetch(id).fetch("primary_skills")
    end

    expect(primaries).to(eq([["change-review"], ["stack-minimality-review"]]))
  end

  it "required text is present" do
    required_text.each do |relative, snippets|
      text = read(relative)

      snippets.each { |snippet| expect(text).to(include(snippet), relative) }
    end
  end

  it "evaluation covers both axes and the missing spec case" do
    evaluation_data = load_yaml(evaluation)
    names = evaluation_data.fetch("cases").map { |entry| entry.fetch("name") }
    expected = %w[spec-gap-behind-clean-standards contract-breach-behind-met-spec no-spec
                  smell-overridden-by-repository]

    expect(evaluation_data.fetch("coverage")).to(eq("static-only"))
    expect(names).to(eq(expected))
  end

  it "adaptations credit the mit licensed source" do
    adapted_skills.each do |name|
      source = read("skills/#{name}/SKILL.md")

      credit.each { |line| expect(source).to(include(line), name) }
    end
  end

  it "change review and ai code review boundaries are disjoint" do
    skills = load_yaml("skill-manifest.yml").fetch("skills")
    cr_triggers = skills.fetch("change-review").fetch("triggers")
    ai_triggers = skills.fetch("ai-code-review").fetch("triggers")
    ai_text = read("skills/ai-code-review/SKILL.md")

    expect(cr_triggers & ai_triggers).to(be_empty)
    expect(read("skills/change-review/SKILL.md")).to(include("ai-code-review"))
    expect(%w[single-file whole-repository].all? { |mode| ai_text.include?(mode) }).to(be(true))
  end

  it "routing cases separate all three review skills" do
    by_id = load_yaml("router/ROUTING_CASES.yml").fetch("cases").to_h do |entry|
      [entry.fetch("id"), entry]
    end
    ids = %w[branch-review-standards-and-spec ai-code-review-generated-change
             diff-simplification-review]

    expect(
      ids.map { |id| by_id.fetch(id).fetch("primary_skills") },
    ).to(eq([%w[change-review], %w[ai-code-review], %w[stack-minimality-review]]))
  end
end
