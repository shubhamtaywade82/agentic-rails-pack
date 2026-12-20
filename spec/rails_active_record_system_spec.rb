# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsActiveRecordSystem") do
  let(:required_paths) do
    %w[
      skills/rails-active-record/SKILL.md
      patterns/rails/active-record-model-boundary.md
      patterns/rails/active-record-query-contract.md
      patterns/rails/active-record-relation-composition.md
      patterns/rails/active-record-scope-contract.md
      patterns/rails/active-record-persistence-lifecycle.md
      patterns/rails/active-record-callback-contract.md
      patterns/rails/active-record-bulk-write-boundary.md
      patterns/rails/active-record-strict-loading.md
      patterns/rails/active-record-deletion-contract.md
      patterns/rails/active-record-testing.md
      evals/rails/active-record-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers skill patterns and evaluation" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"),
                                        encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-active-record")

    expect(skill.fetch("path")).to(eq("skills/rails-active-record/SKILL.md"))
    expect(skill.fetch("triggers")).to(include("Active Record"))
    expect(skill.fetch("triggers")).to(include("ActiveRecord::Relation"))
    expect(skill.fetch("triggers")).to(include("update_all"))
    expect(skill.fetch("triggers")).to(include("after_commit"))
    expect(skill.fetch("triggers")).to(include("strict_loading"))

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    %w[
      active-record-model-boundary
      active-record-query-contract
      active-record-relation-composition
      active-record-scope-contract
      active-record-persistence-lifecycle
      active-record-callback-contract
      active-record-bulk-write-boundary
      active-record-strict-loading
      active-record-deletion-contract
    ].each do |name|
      expect(rails_patterns).to(include("patterns/rails/#{name}.md"))
    end

    testing_patterns = manifest.fetch("patterns").fetch("testing").fetch("paths")

    expect(testing_patterns).to(include("patterns/rails/active-record-testing.md"))

    evaluation_paths = manifest.fetch("evaluations").fetch("rails-active-record").fetch("paths")

    expect(evaluation_paths).to(include("evals/rails/active-record-contract.yml"))
  end

  it "router and agent contract include active record" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-active-record/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Rails Active Record"))
    expect(routing).to(include("rails-active-record"))
    expect(routing).to(include("active-record-query-contract"))
    expect(change_contract).to(include("Rails Active Record changes"))
    expect(change_contract).to(include("ActiveRecord::Relation"))
    expect(change_contract).to(include("default_scope"))
    expect(change_contract).to(include("after_commit"))
    expect(change_contract).to(include("bulk operations"))
  end

  it "evaluation activates expected skills and patterns" do
    evaluation = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "evals/rails/active-record-contract.yml"),
                encoding: "UTF-8"),
    )

    expect(evaluation.fetch("skills")).to(include("rails-active-record"))
    expect(evaluation.fetch("skills")).to(include("rails-database-engineering"))
    expect(evaluation.fetch("patterns")).to(include("active-record-query-contract"))
    expect(evaluation.fetch("patterns")).to(include("active-record-callback-contract"))
    expect(evaluation.fetch("patterns")).to(include("active-record-bulk-write-boundary"))
    expect(evaluation.fetch("patterns")).to(include("active-record-testing"))
  end

  it "skill covers active record lifecycle" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-active-record/SKILL.md"),
                      encoding: "UTF-8")

    [
      "Model boundary",
      "Relation semantics",
      "Query composition",
      "Scopes and default_scope",
      "Loading strategy",
      "Projection and calculations",
      "Persistence lifecycle",
      "Callbacks",
      "Bulk writes and deletes",
      "Deletion semantics",
      "Dirty and persistence state",
      "Transactions and consistency",
      "Security and tenant scope",
      "Performance and capacity",
      "Testing",
    ].each { |section| expect(skill).to(include(section)) }

    expect(skill).to(include("Never use default_scope as an authorization mechanism."))
    expect(skill).to(include("Do not use callbacks to hide"))
    expect(skill).to(include("A bulk operation is not automatically equivalent"))
    expect(skill).to(include("Never replace destroy_all with delete_all"))
    expect(skill).to(include("after_commit"))
  end
end
