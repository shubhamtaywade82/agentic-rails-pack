# frozen_string_literal: true

# Test for SKILL-002: rails-agent-config-security skill invariants.

RSpec.describe("RailsAgentConfigSecuritySkill") do
  let(:skill_path) { File.join(ROOT_DIR, "skills/rails-agent-config-security/SKILL.md") }

  it "skill file exists" do
    expect(File.file?(skill_path)).to(be(true))
  end

  it "skill has correct name in frontmatter" do
    skip("skill file missing") unless File.file?(skill_path)
    content = File.read(skill_path)

    expect(content).to(match(/^name:\s*rails-agent-config-security$/))
  end

  it "description covers trigger keywords" do
    skip("skill file missing") unless File.file?(skill_path)
    content = File.read(skill_path)

    %w[agent.config security rules.poisoning hidden unicode CODEOWNERS
       agent settings supply chain instruction].each do |kw|
      expect(content).to(match(/#{kw.tr('.', '.')}/i))
    end
  end

  it "names dangerous unicode codepoints" do
    skip("skill file missing") unless File.file?(skill_path)
    content = File.read(skill_path)

    expect(content).to(match(/200B.*200F|zero.width/i))
    expect(content).to(match(/202A.*202E|bidirectional|bidi/i))
    expect(content).to(match(/E0000.*E007F|tag character/i))
  end

  it "lists codeowners paths" do
    skip("skill file missing") unless File.file?(skill_path)
    content = File.read(skill_path)

    %w[AGENTS.md .claude .cursor .codex .opencode .agents].each do |path|
      expect(content).to(match(/#{Regexp.escape(path)}/))
    end
  end

  it "states instruction vs settings distinction" do
    skip("skill file missing") unless File.file?(skill_path)
    content = File.read(skill_path)

    expect(content).to(match(/instruction.*file.*persuade|persuade.*model/i))
    expect(content).to(match(/settings.*file.*execute|execute.*without.*model/i))
  end

  it "references owning skills" do
    skip("skill file missing") unless File.file?(skill_path)
    content = File.read(skill_path)

    expect(content).to(include("rails-security"))
  end

  it "scanner template exists" do
    ref = File.join(
      ROOT_DIR, "skills/rails-agent-config-security/references/unicode-scanner-template.md"
    )

    expect(File.file?(ref)).to(be(true))
  end

  it "skill registered in manifest" do
    manifest = File.join(ROOT_DIR, "skill-manifest.yml")

    expect(File.file?(manifest)).to(be(true))
    content = File.read(manifest)

    expect(content).to(include("rails-agent-config-security"))
  end

  it "contract evaluation exists" do
    eval_path = File.join(
      ROOT_DIR, "evals/stack-minimality/rails-agent-config-security-contract.yml"
    )

    expect(File.file?(eval_path)).to(be(true))
  end

  it "routing row exists" do
    routing = File.join(ROOT_DIR, "router/ROUTING.md")

    expect(File.file?(routing)).to(be(true))
    content = File.read(routing)

    expect(content).to(include("rails-agent-config-security"))
  end
end
