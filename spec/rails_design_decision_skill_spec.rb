# frozen_string_literal: true

RSpec.describe("RailsDesignDecisionSkill") do
  def skill_path = File.expand_path("../skills/rails-design-decision/SKILL.md", __dir__)

  it "skill file exists" do
    expect(File.file?(skill_path)).to(be(true))
  end

  it "skill has correct name" do
    skip "skill file missing" unless File.file?(skill_path)

    content = File.read(skill_path)
    expect(content).to(match(/^name:\s*rails-design-decision$/))
  end

  it "defines scope tiers" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)

    %w[S0 S1 S2 S3].each { |tier| expect(content).to(match(/#{tier}/)) }
    expect(content).to(match(/30 LOC/i))
  end

  it "provides idd report template" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)

    expect(content).to(match(/Implementation Design Decision/i))
    expect(content).to(match(/rejected alternative/i))
    expect(content).to(match(/reuse/i))
  end

  it "states tie breaking rules" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)

    expect(content).to(match(/tie.break/i))
    expect(content).to(match(/ADR/i))
    expect(content).to(match(/Vanilla Rails/i))
  end

  it "skill registered in manifest" do
    content = File.read(File.expand_path("../skill-manifest.yml", __dir__))

    expect(content).to(include("rails-design-decision"))
  end

  it "contract evaluation exists" do
    path = File.expand_path("../evals/stack-minimality/rails-design-decision-contract.yml", __dir__)

    expect(File.file?(path)).to(be(true))
  end

  it "routing row exists" do
    content = File.read(File.expand_path("../router/ROUTING.md", __dir__))

    expect(content).to(include("rails-design-decision"))
  end
end
