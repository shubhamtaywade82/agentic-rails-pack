# frozen_string_literal: true

require "json"
require "open3"
require "rbconfig"
require "yaml"

VALID_PLUGIN_API_VALUES = [true, false, "unverified"].freeze

RSpec.describe("RuboCopPluginResolverSystem") do
  it "registry is at schema version 2" do
    expect(registry.fetch("version")).to(eq(2))
  end

  it "registry catalogues eleven official plugins" do
    expect(registry.fetch("official").length).to(eq(11))
  end

  it "registry catalogues ten third-party plugins" do
    expect(registry.fetch("third_party").length).to(eq(10))
  end

  it "registry keeps every plugin name unique across sections" do
    names = (registry.fetch("core") + plugin_entries).map { |entry| entry.fetch("name") }
    expect(names.length).to(eq(names.uniq.length))
  end

  it "registry registers the three newly verified third-party plugins" do
    names = registry.fetch("third_party").map { |entry| entry.fetch("name") }
    expect(names).to(include("rubocop-spellcheck", "rubocop-exception_messages", "rubocop-guardrails"))
  end

  it "registry keeps rubocop-rspec_rails catalogued as an optional official plugin" do
    names = registry.fetch("official").map { |entry| entry.fetch("name") }
    expect(names).to(include("rubocop-rspec_rails"))
  end

  it "registry declares a known detection severity for every plugin" do
    severities = plugin_entries.map { |entry| entry.dig("detection", "severity") }.uniq.sort
    expect(severities).to(eq(%w[advisory opt_in replacement required]))
  end

  it "registry declares a valid plugin_api value for every plugin" do
    values = plugin_entries.map { |entry| entry.dig("loading", "plugin_api") }
    invalid = values.reject { |value| VALID_PLUGIN_API_VALUES.include?(value) }
    expect(invalid).to(eq([]))
  end

  it "registry records a quoted verification date for every plugin" do
    dates = plugin_entries.map { |entry| entry.fetch("verified_at") }
    expect(dates).to(all(match(/\A\d{4}-\d{2}-\d{2}\z/)))
  end

  it "registry records the observed upstream documentation version" do
    expect(registry.dig("source", "observed_rubocop_docs_version")).to(eq("1.93"))
  end

  it "self-check exits zero against the repository's own lockfile and config" do
    _out, _err, status = run_resolver("--self-check")
    expect(status.exitstatus).to(eq(0))
  end

  it "self-check reports the pass in text mode" do
    stdout, _err, _status = run_resolver("--self-check")
    expect(stdout).to(include("RuboCop plugin resolver self-check passed."))
  end

  it "self-check reports status ok in json mode" do
    stdout, _err, _status = run_resolver("--self-check", "--format", "json")
    expect(JSON.parse(stdout).fetch("status")).to(eq("ok"))
  end

  it "always selects rubocop-performance for a plain Ruby project" do
    report = resolve_json("plain_ruby")
    expect(selected_names(report)).to(eq(["rubocop-performance"]))
  end

  it "passes strict resolution for a plain Ruby project" do
    _out, _err, status = run_resolver("--root", fixture("plain_ruby"), "--strict")
    expect(status.exitstatus).to(eq(0))
  end

  it "loads a verified plugin through the plugins directive" do
    report = resolve_json("plain_ruby")
    expect(report.dig("generated_config", "plugins")).to(eq(["rubocop-performance"]))
  end

  it "selects the full Rails and RSpec required set" do
    report = resolve_json("rails_rspec")
    expected = %w[rubocop-capybara rubocop-factory_bot rubocop-performance rubocop-rails
                  rubocop-rspec rubocop-rspec_rails]
    expect(selected_names(report)).to(match_array(expected))
  end

  it "loads verified plugin-api plugins through the plugins directive" do
    report = resolve_json("rails_rspec")
    plugins = report.dig("generated_config", "plugins")
    expect(plugins).to(include("rubocop-performance", "rubocop-rails", "rubocop-rspec", "rubocop-thread_safety"))
  end

  it "annotates unverified plugins with their verification basis" do
    report = resolve_json("rails_rspec")
    capybara = report.fetch("selected").find { |entry| entry["name"] == "rubocop-capybara" }
    expect(capybara.fetch("notes").join).to(match(/unverified|confirmed from installed gem metadata/))
  end

  it "extracts the Ruby version from the lockfile" do
    report = resolve_json("rails_rspec")
    expect(report.fetch("ruby_version")).to(eq("3.3.8"))
  end

  it "extracts the Rails version from the lockfile" do
    report = resolve_json("rails_rspec")
    expect(report.fetch("rails_version")).to(eq("8.1.0"))
  end

  it "selects Minitest when only Minitest is present" do
    report = resolve_json("rails_minitest")
    expect(selected_names(report)).to(include("rubocop-minitest"))
  end

  it "does not require rubocop-rspec without RSpec in the lockfile" do
    report = resolve_json("rails_minitest")
    expect(selected_names(report)).not_to(include("rubocop-rspec"))
  end

  it "selects framework-specific plugins from their gems" do
    report = resolve_json("graphql_sorbet_sequel")
    expected = %w[rubocop-graphql rubocop-performance rubocop-sequel rubocop-sorbet]
    expect(selected_names(report)).to(match_array(expected))
  end

  it "fails strict resolution when a required plugin is missing" do
    _out, _err, status = run_resolver("--root", fixture("missing_required"), "--strict")
    expect(status.exitstatus).to(eq(2))
  end

  it "names the missing required plugin in the report" do
    report = resolve_json("missing_required")
    expect(report.fetch("missing").map { |entry| entry.fetch("name") }).to(eq(["rubocop-rails"]))
  end

  it "reports violations without failing outside strict mode" do
    _out, _err, status = run_resolver("--root", fixture("missing_required"))
    expect(status.exitstatus).to(eq(0))
  end

  it "marks the report status as violations when a plugin is missing" do
    report = resolve_json("missing_required")
    expect(report.fetch("status")).to(eq("violations"))
  end

  it "fails on an incompatible plugin and RuboCop combination in strict mode" do
    _out, _err, status = run_resolver("--root", fixture("incompatible"), "--strict")
    expect(status.exitstatus).to(eq(2))
  end

  it "fails on an incompatible combination even outside strict mode" do
    _out, _err, status = run_resolver("--root", fixture("incompatible"))
    expect(status.exitstatus).to(eq(2))
  end

  it "reports the violated requirement with both versions" do
    report = resolve_json("incompatible")
    entry = report.fetch("incompatible").first
    expected = ["rubocop-performance", ">= 1.89.0, < 2.0", "1.60.0"]
    expect(entry.values_at("name", "requirement", "rubocop")).to(eq(expected))
  end

  it "treats a non-lockfile input as an environment error" do
    _out, _err, status = run_resolver("--root", fixture("malformed"))
    expect(status.exitstatus).to(eq(1))
  end

  it "treats a missing lockfile as an environment error" do
    _out, _err, status = run_resolver("--root", fixture("does_not_exist"))
    expect(status.exitstatus).to(eq(1))
  end

  it "falls back to require for every plugin under RuboCop older than 1.72" do
    report = resolve_json("legacy_versions")
    expect(report.dig("generated_config", "plugins")).to(eq([]))
  end

  it "notes the plugins directive floor for legacy RuboCop" do
    report = resolve_json("legacy_versions")
    notes = report.fetch("selected").flat_map { |entry| entry.fetch("notes") }.join
    expect(notes).to(include("predates the plugins: directive"))
  end

  it "loads rubocop-rails via require below its 2.30 plugin API floor" do
    report = resolve_json("rails_plugin_floor")
    rails = selected_entry(report, "rubocop-rails")
    expect(rails.fetch("loading")).to(eq("require"))
  end

  it "explains the plugin API floor in the notes" do
    report = resolve_json("rails_plugin_floor")
    rails = selected_entry(report, "rubocop-rails")
    expect(rails.fetch("notes").join).to(include("plugin API floor 2.30"))
  end

  it "recommends rubocop-rake for a project with a Rakefile" do
    report = resolve_json("rake_signals")
    expect(report.fetch("advisory").map { |entry| entry.fetch("name") }).to(eq(["rubocop-rake"]))
  end

  it "flags cookstyle as a replacement for a Chef cookbook" do
    report = resolve_json("chef_cookbook")
    expect(report.fetch("replacement").map { |entry| entry.fetch("name") }).to(eq(["cookstyle"]))
  end

  it "still enforces the always-applicable plugin for a Chef cookbook" do
    report = resolve_json("chef_cookbook")
    expect(report.fetch("missing").map { |entry| entry.fetch("name") }).to(eq(["rubocop-performance"]))
  end

  it "accounts for every registry plugin in the coverage list" do
    report = resolve_json("plain_ruby")
    expect(report.fetch("coverage").length).to(eq(plugin_entries.length))
  end

  it "produces an identical resolution digest across runs" do
    first = resolve_json("rails_rspec").fetch("resolution_digest")
    expect(first).to(eq(resolve_json("rails_rspec").fetch("resolution_digest")))
  end

  it "keeps opt-in plugins out of the required set" do
    report = resolve_json("rails_rspec")
    expect(selected_names(report)).not_to(include("rubocop-guardrails", "rubocop-spellcheck"))
  end

  private

  def resolver_path
    File.join(ROOT_DIR, "scripts", "resolve_rubocop_plugins.rb")
  end

  def registry
    YAML.safe_load_file(File.join(ROOT_DIR, "data", "rubocop", "plugins.yml"),
                        permitted_classes: [], aliases: false)
  end

  def plugin_entries
    %w[official third_party].flat_map { |section| registry.fetch(section) }
  end

  def fixture(name)
    File.join(ROOT_DIR, "spec", "fixtures", "rubocop_resolver", name)
  end

  def run_resolver(*args)
    Open3.capture3(RbConfig.ruby, resolver_path, *args.map(&:to_s), chdir: ROOT_DIR)
  end

  def resolve_json(name)
    stdout, _stderr, _status = run_resolver("--root", fixture(name), "--format", "json")
    JSON.parse(stdout)
  end

  def selected_names(report)
    report.fetch("selected").map { |entry| entry.fetch("name") }
  end

  def selected_entry(report, name)
    report.fetch("selected").find { |entry| entry["name"] == name }
  end
end
