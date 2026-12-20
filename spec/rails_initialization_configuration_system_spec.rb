# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsInitializationConfigurationSystem") do
  let(:required_paths) do
    %w[
      skills/rails-initialization-configuration-engineering/SKILL.md
      patterns/rails/configuration-ownership-contract.md
      patterns/rails/configuration-precedence-contract.md
      patterns/rails/initializer-dependency-contract.md
      patterns/rails/lifecycle-hook-contract.md
      patterns/rails/reload-safe-initializer.md
      patterns/rails/boot-external-dependency-boundary.md
      patterns/rails/environment-configuration-contract.md
      patterns/rails/boot-failure-contract.md
      patterns/rails/application-config-contract.md
      patterns/rails/initializer-testing-contract.md
      patterns/rails/boot-performance-contract.md
      evals/rails/initialization-configuration-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each do |path|
      expect(File.file?(File.join(ROOT_DIR, path))).to(be(true), "missing #{path}")
    end
  end

  it "manifest registration" do
    m = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    s = m.fetch("skills").fetch("rails-initialization-configuration-engineering")

    expect(s.fetch("path"))
      .to(eq("skills/rails-initialization-configuration-engineering/SKILL.md"))
    %w[initializer config.initializers config/application.rb config/environment.rb config/boot.rb
       config.ru config.x before_initialize after_initialize to_prepare load_defaults].each do |t|
      expect(s.fetch("triggers")).to(include(t))
    end
    paths = m.fetch("patterns").fetch("rails").fetch("paths")

    required_paths.grep(%r{^patterns/rails/}).each { |path| expect(paths).to(include(path)) }
    expect(m.fetch("patterns").fetch("testing").fetch("paths"))
      .to(include("patterns/rails/initializer-testing-contract.md"))
    evaluation_paths = m.fetch("evaluations")
                        .fetch("rails-initialization-configuration-engineering")
                        .fetch("paths")

    expect(evaluation_paths).to(include("evals/rails/initialization-configuration-contract.yml"))
  end

  it "router agents validator" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(
      File.join(ROOT_DIR,
                "skills/rails-initialization-configuration-engineering/SKILL.md"), encoding: "UTF-8"
    )
    validator = File.read(File.join(ROOT_DIR, "bin/validate"), encoding: "UTF-8")

    expect(routing).to(include("Rails Initialization and Configuration engineering"))
    expect(routing).to(include("rails-initialization-configuration-engineering"))
    expect(change_contract).to(include("Rails initialization/configuration changes"))
    expect(change_contract).to(include("initializer"))
    expect(validator).to(include("rails_initialization_configuration_system_test.rb"))
  end

  it "evaluation contract" do
    e = YAML.safe_load(File.read(
                         File.join(ROOT_DIR,
                                   "evals/rails/initialization-configuration-contract.yml"),
                         encoding: "UTF-8",
                       ))

    expect(e.fetch("skills")).to(include("rails-initialization-configuration-engineering"))
    expect(e.fetch("patterns")).to(include("configuration-precedence-contract"))
    expect(e.fetch("patterns")).to(include("reload-safe-initializer"))
    expect(e.fetch("checks").last).to(eq("scope_control"))
  end

  it "skill contract" do
    s = File.read(
      File.join(ROOT_DIR,
                "skills/rails-initialization-configuration-engineering/SKILL.md"), encoding: "UTF-8"
    )

    %w[Core contract Configuration ownership Configuration precedence Initialization ordering
       Lifecycle hooks and reloading External dependencies at boot Environment separation
       Secrets and configuration safety Testing strategy].each do |x|
      expect(s).to(include(x))
    end
    expect(s).to(include("Do not claim boot correctness from static inspection alone."))
  end
end
