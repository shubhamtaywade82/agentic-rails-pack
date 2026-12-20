# frozen_string_literal: true

require "open3"
require "tmpdir"
require "fileutils"

RSpec.describe("SkillFrontmatterSpecSystem") do
  # The fixture builder is intentionally verbose because this is a system-contract test.
  def with_skill(frontmatter)
    Dir.mktmpdir("ruby-agent-skill-frontmatter-") do |root|
      FileUtils.mkdir_p(File.join(root, "skills", "example-skill"))
      File.write(
        File.join(root, "skills", "example-skill", "SKILL.md"),
        <<~MARKDOWN,
          ---
          #{frontmatter}
          ---
          # Example Skill

          ## Purpose

          Use this skill for the example boundary.

          ## Activate when

          Activate when the task matches the example boundary.

          ## Repository inspection

          Inspect the repository and existing tests first.

          ## Agent review checklist

          - [ ] Existing conventions inspected

          ## Verification

          Run the relevant tests and report evidence.

          ## Source foundation

          Use repository and source-backed guidance.

          ## Failure modes

          Avoid guessing when evidence is missing.
        MARKDOWN
      )

      manifest = <<~YAML
        version: 2
        name: ruby-agent-skills

        defaults:
          agent_workflow: agent-workflow
          require_repository_inspection: true

        skills:
          example-skill:
            family: ruby
            path: skills/example-skill/SKILL.md
            triggers:
              - example boundary
      YAML

      if frontmatter.include?("compatibility:")
        manifest = manifest.sub(
          "    triggers:\n      - example boundary\n",
          "    triggers:\n      - example boundary\n    compatibility:\n      ruby: \">= 3.3\"\n",
        )
      end

      File.write(File.join(root, "skill-manifest.yml"), manifest)

      yield(root)
    end
  end

  def run_validator(root)
    Open3.capture3(
      RbConfig.ruby,
      File.join(ROOT_DIR, "scripts", "validate_skills.rb"),
      "--root",
      root,
      chdir: ROOT_DIR,
    )
  end

  it "valid frontmatter with optional fields passes" do
    with_skill(<<~YAML.strip) do |root|
      name: example-skill
      description: "Handles the example boundary and its verification workflow."
      license: Apache-2.0
      compatibility: "Requires Ruby 3.3+"
      metadata:
        owner: ruby-agent-skills
        version: "1"
      allowed-tools: "Read Bash(git:*)"
    YAML
      stdout, stderr, status = run_validator(root)

      expect(status).to(be_success, "#{stdout}\n#{stderr}")
      expect(stdout).to(include("Validated 1 skills."))
    end
  end

  it "name must match agent skills naming contract" do
    invalid_names = [
      "Example-skill",
      "example_skill",
      "example--skill",
      "example skill",
    ]

    invalid_names.each do |name|
      with_skill(<<~YAML.strip) do |root|
        name: "#{name}"
        description: "A valid description."
      YAML
        stdout, stderr, status = run_validator(root)

        message = "unexpectedly accepted #{name.inspect}: #{stdout}#{stderr}"

        expect(status).not_to(be_success, message)

        expect(stderr).to(include("name must use lowercase letters, numbers, and single hyphens"))
      end
    end
  end

  it "name maximum length is enforced" do
    with_skill(<<~YAML.strip) do |root|
      name: "#{'a' * 65}"
      description: "A valid description."
    YAML
      _stdout, stderr, status = run_validator(root)

      expect(status).not_to(be_success)
      expect(stderr).to(include("name must be <= 64 characters"))
    end
  end

  it "name and description must be strings" do
    with_skill(<<~YAML.strip) do |root|
      name: 123
      description: 456
    YAML
      _stdout, stderr, status = run_validator(root)

      expect(status).not_to(be_success)
      expect(stderr).to(include("name must be a non-empty string"))
      expect(stderr).to(include("description must be a non-empty string"))
    end
  end

  it "description and compatibility length limits are enforced" do
    long_description = "d" * 1025
    long_compatibility = "c" * 501

    with_skill(<<~YAML) do |root|
      name: example-skill
      description: #{long_description.inspect}
      compatibility: #{long_compatibility.inspect}
    YAML
      _stdout, stderr, status = run_validator(root)

      expect(status).not_to(be_success)
      expect(stderr).to(include("description must be <= 1024 characters"))
      expect(stderr).to(include("compatibility must be <= 500 characters"))
    end
  end

  it "optional frontmatter types are validated" do
    with_skill(<<~YAML.strip) do |root|
      name: example-skill
      description: "A valid description."
      metadata:
        owner: 123
      license:
        - MIT
      allowed-tools:
        - Read
    YAML
      _stdout, stderr, status = run_validator(root)

      expect(status).not_to(be_success)
      messages = [
        "metadata must be a mapping of string keys to string values",
        "license must be a string",
        "allowed-tools must be a string",
      ]

      expect(messages.all? { |message| stderr.include?(message) }).to(be(true))
    end
  end

  # The official skills-ref validator rejects any field outside the spec, so
  # this validator must too (a top-level `family:` once failed 15 skills).
  it "fields outside the agent skills specification are rejected" do
    with_skill(<<~YAML.strip) do |root|
      name: example-skill
      description: "Handles the example boundary."
      family: ruby
    YAML
      _stdout, stderr, status = run_validator(root)

      expect(status).not_to(be_success)
      expect(stderr).to(include("frontmatter field family is not in the Agent Skills specification"))
    end
  end

  # A skill installed alone (npx skills add --skill) has no sibling skills or
  # pattern catalog at repository paths, so it must reference them by name.
  it "repository path references are rejected" do
    with_skill(<<~YAML.strip) do |root|
      name: example-skill
      description: "Handles the example boundary."
    YAML
      skill = File.join(root, "skills", "example-skill", "SKILL.md")
      File.write(skill, "#{File.read(skill)}\nUse `patterns/rails/idempotent-request.md`.\n")
      _stdout, stderr, status = run_validator(root)

      expect(status).not_to(be_success)
      expect(stderr).to(include("repository path patterns/rails/idempotent-request.md does not exist"))
    end
  end
end
