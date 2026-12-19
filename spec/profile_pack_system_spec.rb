# frozen_string_literal: true

require "json"

RSpec.describe("ProfilePackSystem") do
  let(:profile_path) { File.join(ROOT_DIR, "stack-pack", "agentic-rails-pack", "profile.json") }
  let(:risk_bands) { %w[R0 R1 R2 R3 R4] }

  def data
    @data ||= JSON.parse(File.read(profile_path))
  end

  def assert_argv_entry(name, argv)
    expect(name).to(be_a(String))
    expect(name).not_to(be_empty)
    expect(argv).to(be_a(Array))
    expect(argv.all? { |a| a.is_a?(String) && !a.empty? }).to(be(true))
  end

  it "artifact exists and parses" do
    expect(File.file?(profile_path)).to(be(true))
    expect(data).to(be_a(Hash))
  end

  it "required top level keys" do
    %w[id stack impactRules commands significance conventions].each do |k|
      expect(data.key?(k)).to(be(true))
    end
  end

  it "id and stack" do
    expect(data["id"]).to(eq("agentic-rails-pack"))
    expect(data["stack"]).to(eq("agentic-rails"))
  end

  it "impact rules is non empty array" do
    expect(data["impactRules"]).to(be_a(Array))
    expect(data["impactRules"]).not_to(be_empty)
  end

  it "impact rules have pattern and risk" do
    data["impactRules"].each do |rule|
      expect(rule.key?("pattern")).to(be(true))
      expect(rule["pattern"]).to(be_a(String))
      expect(rule["pattern"]).not_to(be_empty)
      expect(risk_bands).to(include(rule["risk"]))
    end
  end

  it "commands shape" do
    cmds = data["commands"]

    expect(cmds).to(be_a(Hash))
    expect(cmds).not_to(be_empty)
    cmds.each { |name, argv| assert_argv_entry(name, argv) }
  end

  it "significance shape" do
    sig = data["significance"]

    expect(sig).to(be_a(Hash))
    expect(sig["maxRuntimeMs"]).to(be_a(Integer))
    expect(sig["maxRuntimeMs"]).to(be > 0)
    expect(sig["maxOutputBytes"]).to(be_a(Integer))
    expect(sig["maxOutputBytes"]).to(be > 0)
  end

  it "conventions shape" do
    convs = data["conventions"]

    expect(convs).to(be_a(Array))
    convs.each do |c|
      expect(c).to(be_a(String))
      expect(c).not_to(be_empty)
    end
    expect(convs.any? { |c| c.include?("Minitest") && c.include?("RSpec") }).to(be(true))
  end

  it "commands include minitest and security audit" do
    cmds = data["commands"]

    expect(cmds["test_minitest"]).to(eq(%w[bin/rails test]))
    expect(cmds["audit"]).to(eq(%w[bundle exec bundler-audit check]))
  end
end
