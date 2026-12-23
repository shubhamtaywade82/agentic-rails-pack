# frozen_string_literal: true

require "yaml"

RSpec.describe("RSpecBetterSpecsAudit") do
  let(:audit) do
    File.read(File.join(ROOT_DIR, "patterns/testing/rspec-betterspecs-audit.md"), encoding: "UTF-8")
  end
  let(:extension) { Gem::Specification.find_by_name("rubocop-rspec") }
  let(:extension_defaults) do
    YAML.safe_load_file(File.join(extension.full_gem_path, "config/default.yml"))
  end
  let(:configs) do
    {
      project: YAML.safe_load_file(File.join(ROOT_DIR, ".rubocop.yml")),
      todo: YAML.safe_load_file(File.join(ROOT_DIR, ".rubocop_todo.yml")),
    }
  end

  it "matches the locked and installed rubocop-rspec version" do
    lockfile = File.read(File.join(ROOT_DIR, "Gemfile.lock"), encoding: "UTF-8")
    lock_version = lockfile.match(/^    rubocop-rspec \\(([^)]+)\\)$/)&.fetch(1)

    expect([lock_version, extension.version.to_s]).to(eq(["3.10.2", "3.10.2"]))
  end

  it "maps every base RSpec cop to the pinned upstream default and pack overrides" do
    expect(cop_inventory_errors).to(eq([]))
  end

  it "keeps the RSpec Rails status cop explicitly optional" do
    expect(optional_rspec_rails_plugin_state).to(eq([true, false, false]))
  end

  it "documents the exact runtime configuration for expect-only syntax" do
    expect(audit).to(include("expectations.syntax = :expect"))
  end

  private

  def cop_inventory_errors
    inventory_rows.flat_map { |row|
      cop = row.fetch(:cop)
      next ["#{cop}: missing from the installed extension"] unless extension_defaults.key?(cop)

      defaults = extension_defaults.fetch(cop)
      todo = configs.fetch(:todo).fetch(cop, {})
      actual_default = enabled_state(defaults.fetch("Enabled", true))
      actual_project = configs.fetch(:project).key?(cop) ? "explicit" : "inherited"
      actual_todo = Array(todo["Exclude"]).empty? ? "none" : "file exclusions"
      expected = [row.fetch(:default), row.fetch(:project), row.fetch(:todo)]
      actual = [actual_default, actual_project, actual_todo]

      actual == expected ? [] : ["#{cop}: expected #{expected.inspect}, got #{actual.inspect}"]
    } + missing_or_extra_cop_errors
  end

  def inventory_rows
    audit.lines.filter_map do |line|
      next unless line.start_with?("| `RSpec/")

      cells = line.split("|").map(&:strip)
      {
        cop: cells.fetch(1).delete_prefix("`").delete_suffix("`"),
        default: cells.fetch(2),
        project: cells.fetch(3),
        todo: cells.fetch(4),
      }
    end
  end

  def missing_or_extra_cop_errors
    mapping = audit.split("## Mapping table:", 2).fetch(1).split("## Pinned cop status", 2).fetch(0)
    referenced = mapping.scan(%r{`(RSpec/[A-Za-z0-9]+)`}).flatten.uniq.sort
    documented = inventory_rows.map { |row| row.fetch(:cop) }.uniq.sort

    missing = referenced - documented
    extra = documented - referenced
    errors = []
    errors << "missing inventory rows: #{missing.join(', ')}" unless missing.empty?
    errors << "unused inventory rows: #{extra.join(', ')}" unless extra.empty?
    errors
  end

  def optional_rspec_rails_plugin_state
    catalog = YAML.safe_load_file(File.join(ROOT_DIR, "data/rubocop/plugins.yml"))
    plugin_names = %w[official third_party].flat_map do |section|
      catalog.fetch(section).map { |plugin| plugin.fetch("name") }
    end
    locked = File.read(File.join(ROOT_DIR, "Gemfile.lock"), encoding: "UTF-8")
    loaded_plugins = Array(configs.fetch(:project).fetch("plugins"))

    [
      plugin_names.include?("rubocop-rspec_rails"),
      locked.include?("rubocop-rspec_rails ("),
      loaded_plugins.include?("rubocop-rspec_rails"),
    ]
  end

  def enabled_state(value)
    case value
    when true then "enabled"
    when false then "disabled"
    else value.to_s
    end
  end
end
