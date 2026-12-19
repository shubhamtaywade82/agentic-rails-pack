# frozen_string_literal: true

RSpec.describe("RailsExecutableArchitectureSkill") do
  def skill_path
    File.expand_path("../skills/rails-executable-architecture/SKILL.md", __dir__)
  end

  it "skill file exists" do
    expect(File.file?(skill_path)).to(be(true))
  end

  it "skill has correct name" do
    skip "skill file missing" unless File.file?(skill_path)

    content = File.read(skill_path)
    expect(content).to(match(/^name:\s*rails-executable-architecture$/))
  end

  it "description covers trigger keywords" do
    skip "skill file missing" unless File.file?(skill_path)

    content = File.read(skill_path)
    %w[ArchSpec Packwerk architecture specification layer boundar domain boundar].each do |kw|
      expect(content).to(match(/#{kw}/i))
    end
  end

  it "names four archspec rule types" do
    skip "skill file missing" unless File.file?(skill_path)

    content = File.read(skill_path)
    %w[cannot_use must_be_empty cannot_reference_constants can_only_use].each do |rule|
      expect(content).to(match(/#{rule}/))
    end
  end

  it "describes archspec todo ratchet" do
    skip "skill file missing" unless File.file?(skill_path)

    content = File.read(skill_path)
    expect(content).to(include("archspec_todo"))
    expect(content).to(match(/check.todo/))
  end

  it "describes packwerk boundaries" do
    skip "skill file missing" unless File.file?(skill_path)

    content = File.read(skill_path)
    expect(content).to(match(/Packwerk/i))
    expect(content).to(match(/enforce_dependencies/i))
    expect(content).to(match(/constant.reference/i))
  end

  it "states vertical vs horizontal" do
    skip "skill file missing" unless File.file?(skill_path)

    content = File.read(skill_path)
    expect(content).to(match(/vertical/i))
    expect(content).to(match(/horizontal/i))
  end

  it "skill registered in manifest" do
    content = File.read(File.expand_path("../skill-manifest.yml", __dir__))

    expect(content).to(include("rails-executable-architecture"))
  end

  it "contract evaluation exists" do
    path = File.expand_path("../evals/stack-minimality/rails-executable-architecture-contract.yml",
                            __dir__)

    expect(File.file?(path)).to(be(true))
  end

  it "routing row exists" do
    content = File.read(File.expand_path("../router/ROUTING.md", __dir__))

    expect(content).to(include("rails-executable-architecture"))
  end
end
