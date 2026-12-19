# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsEnginesRailtiesSystem") do
  let(:required_paths) do
    %w[
      skills/rails-engines-railties-engineering/SKILL.md
      patterns/rails/engine-boundary-contract.md
      patterns/rails/engine-namespace-isolation.md
      patterns/rails/engine-mount-routing-contract.md
      patterns/rails/engine-configuration-boundary.md
      patterns/rails/railtie-initialization-boundary.md
      patterns/rails/engine-autoloading-contract.md
      patterns/rails/engine-dependency-compatibility.md
      patterns/rails/engine-host-override-contract.md
      patterns/rails/engine-generator-task-contract.md
      patterns/rails/engine-asset-integration-contract.md
      patterns/rails/engine-dummy-app-testing.md
      patterns/rails/engine-cross-engine-composition.md
      evals/rails/engines-railties-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each { |p| expect(File.file?(File.join(ROOT_DIR, p))).to(be(true)) }
  end

  it "manifest registration" do
    m = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    s = m.fetch("skills").fetch("rails-engines-railties-engineering")

    expect(s.fetch("path")).to(eq("skills/rails-engines-railties-engineering/SKILL.md"))
    %w[Rails::Engine Rails::Railtie Engine Railtie plugin mountable isolate_namespace engine routes engine.rb railtie.rb generators engine gemspec].each { |t| expect(s.fetch("triggers")).to(include(t)) }
    rails = m.fetch("patterns").fetch("rails").fetch("paths")

    required_paths.grep(%r{^patterns/rails/}).each { |p| expect(rails).to(include(p)) }
    expect(m.fetch("patterns").fetch("testing").fetch("paths"))
      .to(include("patterns/rails/engine-dummy-app-testing.md"))
    eval_paths = m.fetch("evaluations").fetch("rails-engines-railties-engineering").fetch("paths")
    expect(eval_paths).to(include("evals/rails/engines-railties-contract.yml"))
  end

  it "router agents validator" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(
      File.join(ROOT_DIR,
                "skills/rails-engines-railties-engineering/SKILL.md"), encoding: "UTF-8"
    )
    validator = File.read(File.join(ROOT_DIR, "bin/validate"), encoding: "UTF-8")

    expect(routing).to(include("Rails Engines and Railties engineering"))
    expect(routing).to(include("rails-engines-railties-engineering"))
    expect(change_contract).to(include("Rails Engine/Railtie changes"))
    expect(change_contract).to(include("isolate_namespace"))
    expect(validator).to(include("rails_engines_railties_system_test.rb"))
  end

  it "evaluation contract" do
    e = YAML.safe_load(File.read(File.join(ROOT_DIR, "evals/rails/engines-railties-contract.yml"),
                                 encoding: "UTF-8"))

    expect(e.fetch("skills")).to(include("rails-engines-railties-engineering"))
    expect(e.fetch("patterns")).to(include("engine-namespace-isolation"))
    expect(e.fetch("patterns")).to(include("engine-dummy-app-testing"))
    expect(e.fetch("checks").last).to(eq("scope_control"))
  end

  it "skill contract" do
    s = File.read(File.join(ROOT_DIR, "skills/rails-engines-railties-engineering/SKILL.md"),
                  encoding: "UTF-8")

    [
      "Core contract", "Repository inspection", "Engine boundary and isolation",
      "Mounting and routing",
      "Engine configuration", "Railtie and initialization", "Dependencies and compatibility",
      "Autoloading and load order", "Generators, tasks, and migrations", "Testing strategy"
    ].each { |x| expect(s).to(include(x)) }
    expect(s).to(include(
                   "Do not claim engine compatibility or isolation from static structure alone.",
                 ))
  end
end
