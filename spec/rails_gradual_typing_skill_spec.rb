# frozen_string_literal: true

RSpec.describe("RailsGradualTypingSkill") do
  def skill_path = File.expand_path("../skills/rails-gradual-typing/SKILL.md", __dir__)

  it "skill file exists" do
    expect(File.file?(skill_path)).to(be(true))
  end

  it "skill has correct name" do
    skip "skill file missing" unless File.file?(skill_path)

    content = File.read(skill_path)
    expect(content).to(match(/^name:\s*rails-gradual-typing$/))
  end

  it "names sorbet and rbs" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)

    expect(content).to(include("Sorbet"))
    expect(content).to(match(/RBS/i))
    expect(content).to(match(/Steep/i))
  end

  it "states selective seam principle" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)

    expect(content).to(match(/selective.*seam|seam.*typing/i))
  end

  it "skill registered in manifest" do
    expect(File.read(File.expand_path("../skill-manifest.yml",
                                      __dir__))).to(include("rails-gradual-typing"))
  end

  it "contract evaluation exists" do
    expect(File.file?(File.expand_path(
                        "../evals/stack-minimality/rails-gradual-typing-contract.yml", __dir__
                      ))).to(be(true))
  end

  it "routing row exists" do
    expect(File.read(File.expand_path("../router/ROUTING.md",
                                      __dir__))).to(include("rails-gradual-typing"))
  end
end
