# frozen_string_literal: true

require "yaml"

# Pins the verification gates added to their owning skills (Iteration 156) so
# a later edit cannot silently drop one. Each gate lives in the skill that
# owns the boundary; no new skill was created for them.
RSpec.describe("EngineeringGatesSystem") do
  let(:gates) do
    {
      "skills/rails-engines-railties-engineering/SKILL.md" => [
        "### Installer generators must be rerunnable",
        "**Rerun** the generator; the second run must leave the host unchanged",
        "### Extracting host code into an engine",
        "confirm that the dummy application boots",
      ],
      "skills/rails-performance/references/query-performance.md" => [
        "## Query-count regression gate",
        "`assert_queries_count(3) { get orders_path }`",
        "make_database_queries(count: 3)",
        "`EXPLAIN ANALYZE` executes the query",
      ],
      "skills/rails-hotwire/SKILL.md" => [
        "prove that before enhancing it",
        "`driven_by :rack_test`",
      ],
      "skills/ruby-tdd-refactoring/SKILL.md" => [
        "Characterization gate:",
        "Never combine a structural change and a behavior change in one commit.",
      ],
      "skills/rails-database-engineering/references/seed-data.md" => [
        "## Seeds must be rerunnable",
        "`find_or_create_by!(natural_key: ...)`",
        "## Secrets never live in seeds",
        "Run `bin/rails db:seed` twice",
      ],
      "skills/change-review/SKILL.md" => [
        "## Always-critical findings",
        "`params.permit!`",
        "real `file:line` from the diff",
      ],
      "skills/rails-authorization/SKILL.md" => [
        "Verify denial with tests, not by trying an action by hand.",
        "authorizing the `/graphql` controller action is not enough",
      ],
      "skills/rails-api-integration/references/graphql.md" => [
        "def self.authorized?(object, context)",
        "def self.scope_items(items, context)",
        "use GraphQL::Dataloader",
        "`max_depth` and `max_complexity`",
        "disable_introspection_entry_points",
      ],
    }
  end

  let(:triggers) do
    {
      "rails-api-integration" => ["GraphQL", "graphql-ruby", "GraphQL Dataloader"],
      "rails-database-engineering" => ["db:seed", "seeds.rb"],
      "rails-engines-railties-engineering" => ["install generator", "engine extraction"],
      "rails-performance" => ["query count", "assert_queries_count"],
    }
  end

  def read(relative)
    File.read(File.join(ROOT_DIR, relative), encoding: "UTF-8")
  end

  it "each gate is stated in its owning skill" do
    gates.each do |relative, phrases|
      text = read(relative)

      phrases.each { |phrase| expect(text).to(include(phrase), "#{relative} lost: #{phrase}") }
    end
  end

  it "new references are linked from their skill" do
    {
      "skills/rails-database-engineering/SKILL.md" => "references/seed-data.md",
      "skills/rails-api-integration/SKILL.md" => "references/graphql.md",
    }.each { |skill, reference| expect(read(skill)).to(include("](#{reference})")) }
  end

  it "gates are routable from manifest triggers" do
    skills = YAML.safe_load(read("skill-manifest.yml")).fetch("skills")

    triggers.each do |skill, skill_triggers|
      skill_triggers.each { |trigger| expect(skills.fetch(skill).fetch("triggers")).to(include(trigger)) }
    end
  end

  it "graphql routing keeps policy with authorization" do
    routing = read("router/ROUTING.md")

    expect(routing).to(include("### GraphQL (graphql-ruby)"))
    expect(routing).to(include("| Protect GraphQL objects, fields, mutations, or lists | rails-authorization |"))
  end

  it "validator executes this system test" do
    expect(read("bin/validate")).to(include("test/engineering_gates_system_test.rb"))
  end
end
