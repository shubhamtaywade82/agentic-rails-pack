# frozen_string_literal: true

RSpec.describe("RailsStructuralAnalysisSkill") do
  def skill_path = File.expand_path("../skills/rails-structural-analysis/SKILL.md", __dir__)

  it "skill file exists" do
    expect(File.file?(skill_path)).to(be(true))
  end

  it "skill has correct name" do
    skip "skill file missing" unless File.file?(skill_path)

    content = File.read(skill_path)
    expect(content).to(match(/^name:\s*rails-structural-analysis$/))
  end

  it "names three tools with failure modes" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)

    %w[Flay Reek Flog].each { |tool| expect(content).to(match(/#{tool}/)) }
    expect(content).to(match(/duplication/i))
    expect(content).to(match(/smell/i))
  end

  it "describes rubycritic branch delta" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)

    expect(content).to(match(/RubyCritic/i))
    expect(content).to(match(/mode.ci/i))
  end

  it "provides reek rails config" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)

    expect(content).to(match(/reek/i))
    expect(content).to(match(/IrresponsibleModule/i))
  end

  it "skill registered in manifest" do
    content = File.read(File.expand_path("../skill-manifest.yml", __dir__))

    expect(content).to(include("rails-structural-analysis"))
  end

  it "contract evaluation exists" do
    path = File.expand_path("../evals/stack-minimality/rails-structural-analysis-contract.yml",
                            __dir__)

    expect(File.file?(path)).to(be(true))
  end

  it "routing row exists" do
    content = File.read(File.expand_path("../router/ROUTING.md", __dir__))

    expect(content).to(include("rails-structural-analysis"))
  end
end
