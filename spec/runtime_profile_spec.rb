# frozen_string_literal: true

require "fileutils"
require "tmpdir"
require_relative "../lib/ruby_agent_skills/runtime_profile"

RSpec.describe "RuntimeProfile" do
  def with_repo(files)
    Dir.mktmpdir do |root|
      files.each do |path, content|
        full_path = File.join(root, path)
        FileUtils.mkdir_p(File.dirname(full_path))
        File.write(full_path, content)
      end
      yield root
    end
  end

  def read_skill(name)
    File.read(File.join(ROOT, "skills", name, "SKILL.md"), encoding: "UTF-8")
  end

  it "prefers lockfile ruby and resolves rails and bundler" do
    with_repo(
      ".ruby-version" => "3.3.6\n",
      "Gemfile" => <<~RUBY,
        source "https://rubygems.org"
        ruby ">= 3.2"
        gem "rails", "~> 8.1"
      RUBY
      "Gemfile.lock" => <<~LOCK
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

      expect(profile.fetch("ruby").fetch("resolved")).to eq("3.3.6p108")
      expect(profile.fetch("ruby").fetch("status")).to eq("resolved")
      expect(profile.fetch("rails").fetch("resolved")).to eq("8.1.3.1")
      expect(profile.fetch("bundler").fetch("resolved")).to eq("2.6.9")
    end
  end
end