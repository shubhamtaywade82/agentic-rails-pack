# frozen_string_literal: true

RSpec.describe("RailsQualityGateSkill") do
  def skill_path
    File.expand_path("../skills/rails-quality-gate/SKILL.md", __dir__)
  end

  it "skill file exists" do
    expect(File.file?(skill_path)).to(be(true))
  end

  it "skill has correct name in frontmatter" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)

    expect(content).to(match(/^name:\s*rails-quality-gate$/))
  end

  it "description covers trigger keywords" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)

    %w[quality.gate lint.gate verification entrypoint baseline ratchet].each do |kw|
      expect(content).to(match(/#{kw}/i))
    end
  end

  it "names at least five cop families" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)
    cop_families = %w[Lint/SuppressedException Rails/SkipsModelValidations Rails/FindEach
                      Metrics/AbcSize Metrics/MethodLength]
    named = cop_families.count { |cop| content.include?(cop) }

    expect(named).to(be >= 5)
  end

  it "standardizes exit codes" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)

    expect(content).to(match(/exit\s+(code\s*)?0.*pass/i))
    expect(content).to(match(/exit\s+(code\s*)?2.*violation/i))
    expect(content).to(match(/exit\s+(code\s*)?1.*environment/i))
  end

  it "states baseline shrink only rule" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)
    pattern = /shrink.only|only.*shrink|never.*grow|must.*not.*grow/i

    expect(content).to(match(pattern))
  end

  it "references owning skills without duplicating" do
    skip "skill file missing" unless File.file?(skill_path)
    content = File.read(skill_path)

    expect(content).to(include("rubocop"))
    expect(content).to(include("rails-security"))
  end

  it "skill registered in manifest" do
    manifest = File.expand_path("../skill-manifest.yml", __dir__)

    expect(File.file?(manifest)).to(be(true))
    content = File.read(manifest)

    expect(content).to(include("rails-quality-gate"))
  end

  it "contract evaluation exists" do
    eval_path = File.expand_path("../evals/stack-minimality/rails-quality-gate-contract.yml",
                                 __dir__)

    expect(File.file?(eval_path)).to(be(true))
  end

  it "routing row exists" do
    routing = File.expand_path("../router/ROUTING.md", __dir__)

    expect(File.file?(routing)).to(be(true))
    content = File.read(routing)

    expect(content).to(include("rails-quality-gate"))
  end
end
