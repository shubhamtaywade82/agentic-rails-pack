# frozen_string_literal: true

RSpec.describe("RailsGitHooksSkill") do
  def skill_path = File.expand_path("../skills/rails-git-hooks/SKILL.md", __dir__)

  it "skill file exists" do
    expect(File.file?(skill_path)).to(be(true))
  end

  it "skill has correct name" do
    skip "skill file missing" unless File.file?(skill_path)

    content = File.read(skill_path)
    expect(content).to(match(/^name:\s*rails-git-hooks$/))
  end

  it "names lefthook strong migrations bullet" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)

    expect(content).to(match(/lefthook/i))
    expect(content).to(match(/strong_migrations/i))
    expect(content).to(match(/Bullet/i))
  end

  it "skill registered in manifest" do
    expect(File.read(File.expand_path("../skill-manifest.yml",
                                      __dir__))).to(include("rails-git-hooks"))
  end

  it "contract evaluation exists" do
    expect(File.file?(File.expand_path("../evals/stack-minimality/rails-git-hooks-contract.yml",
                                       __dir__))).to(be(true))
  end

  it "routing row exists" do
    expect(File.read(File.expand_path("../router/ROUTING.md",
                                      __dir__))).to(include("rails-git-hooks"))
  end
end
