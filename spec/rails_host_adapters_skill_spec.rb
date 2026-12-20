# frozen_string_literal: true

RSpec.describe("RailsHostAdaptersSkill") do
  def skill_path = File.expand_path("../skills/rails-host-adapters/SKILL.md", __dir__)

  it "skill file exists" do
    expect(File.file?(skill_path)).to(be(true))
  end

  it "skill has correct name" do
    skip "skill file missing" unless File.file?(skill_path)

    content = File.read(skill_path)
    expect(content).to(match(/^name:\s*rails-host-adapters$/))
  end

  it "names four hosts" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)

    %w[Claude Code Cursor OpenCode Codex].each do |host|
      expect(content).to(match(/#{host}/))
    end
  end

  it "states thin adapter principle" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)

    expect(content).to(match(/thin.adapter|delegate.*gate|never.*duplicate.*lint/i))
  end

  it "describes exit code blocking" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)

    expect(content).to(match(/exit.*code.*2|exit.*2.*block/i))
  end

  it "skill registered in manifest" do
    content = File.read(File.expand_path("../skill-manifest.yml", __dir__))

    expect(content).to(include("rails-host-adapters"))
  end

  it "contract evaluation exists" do
    path = File.expand_path("../evals/stack-minimality/rails-host-adapters-contract.yml", __dir__)

    expect(File.file?(path)).to(be(true))
  end

  it "routing row exists" do
    content = File.read(File.expand_path("../router/ROUTING.md", __dir__))

    expect(content).to(include("rails-host-adapters"))
  end
end
