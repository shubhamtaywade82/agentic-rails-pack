# frozen_string_literal: true

require "fileutils"
require "rspec"
require "tmpdir"
require_relative "../lib/ruby_agent_skills/runtime_profile"

RSpec.describe("RuntimeProfileTest") do
  def with_repo(files)
    Dir.mktmpdir do |root|
      files.each do |path, content|
        full_path = File.join(root, path)
        FileUtils.mkdir_p(File.dirname(full_path))
        File.write(full_path, content)
      end
      yield(root)
    end
  end

  it "test_prefers_lockfile_ruby_and_resolves_rails_and_bundler" do
    with_repo(
      ".ruby-version" => "3.3.6\n",
      "Gemfile" => <<~RUBY,
        source "https://rubygems.org"
        ruby ">= 3.2"
        gem "rails", "~> 8.1"
      RUBY
      "Gemfile.lock" => <<~LOCK,
        GEM
          specs:
            rails (8.1.3.1)

        RUBY VERSION
           ruby 3.3.6p108

        BUNDLED WITH
           2.6.9
      LOCK
    ) do |root|
      profile = RubyAgentSkills::RuntimeProfile.call(root)

      expect(profile.fetch("ruby").fetch("resolved")).to(eq("3.3.6p108"))
      expect(profile.fetch("ruby").fetch("status")).to(eq("resolved"))
      expect(profile.fetch("rails").fetch("resolved")).to(eq("8.1.3.1"))
      expect(profile.fetch("bundler").fetch("resolved")).to(eq("2.6.9"))
    end
  end

  it "test_reports_conflicting_exact_ruby_evidence" do
    with_repo(
      ".ruby-version" => "3.3.6\n",
      "Gemfile.lock" => <<~LOCK,
        RUBY VERSION
           ruby 3.2.4p0

        BUNDLED WITH
           2.5.0
      LOCK
    ) do |root|
      profile = RubyAgentSkills::RuntimeProfile.call(root)

      expect(profile.fetch("ruby").fetch("resolved")).to(be_nil)
      expect(profile.fetch("ruby").fetch("conflict")).to(be(true))
      expect(profile.fetch("ruby").fetch("status")).to(eq("conflict"))
    end
  end

  it "test_preserves_gemfile_and_gemspec_constraints_without_claiming_resolution" do
    with_repo(
      "Gemfile" => <<~RUBY,
        source "https://rubygems.org"
        ruby "~> 3.3"
        gem "rails", "~> 8.1"
      RUBY
      "app.gemspec" => <<~RUBY,
        Gem::Specification.new do |spec|
          spec.required_ruby_version = ">= 3.2"
        end
      RUBY
    ) do |root|
      profile = RubyAgentSkills::RuntimeProfile.call(root)

      expect(profile.fetch("ruby").fetch("status")).to(eq("constrained"))
      expect(profile.fetch("ruby").fetch("resolved")).to(be_nil)
      expect(profile.fetch("rails").fetch("status")).to(eq("constrained"))
      expect(profile.fetch("rails").fetch("resolved")).to(be_nil)
    end
  end

  it "test_ruby_skills_cover_ruby34_and_40_runtime_traps" do
    core = read_skill("ruby-core")
    compat = read_skill("ruby-runtime-compatibility")
    conc = read_skill("ruby-concurrency")

    assert_tokens(core, ["Data.define", "chilled", "frozen_string_literal", "Ruby 3.2"])
    assert_tokens(compat, %w[base64 ostruct csv benchmark URI.parse OpenSSL cgi/escape])
    assert_tokens(conc, ["Ractor::Port", "connection pool", "Fiber"])
  end

  private

  def read_skill(name)
    File.read(File.join(File.expand_path("..", __dir__), "skills", name, "SKILL.md"),
              encoding: "UTF-8")
  end

  def assert_tokens(text, tokens)
    missing = tokens.reject { |tok| text.include?(tok) }

    expect(missing).to(be_empty, "missing tokens: #{missing.join(', ')}")
  end
end
