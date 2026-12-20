# frozen_string_literal: true

require "open3"
require "rbconfig"
require "tmpdir"
require "fileutils"

RSpec.describe("FrameworkDriftSystem") do
  let(:registry_yaml) do
    <<~YAML
      version: 1
      policy:
        scan_roots:
          - skills
        languages:
          - ruby
        default_framework: rails
      entries:
        rails-update-attributes:
          framework: rails
          status: removed
          version: "6.1"
          symbol: ActiveRecord::Base#update_attributes / #update_attributes!
          match: '\\bupdate_attributes!?\\b'
          example: 'order.update_attributes(status: :paid)'
          replacement: update / update!
          source_url: https://guides.rubyonrails.org/v6.1.5/6_1_release_notes.html
          source_section: Active Record removals
    YAML
  end

  def with_fixture(markdown)
    Dir.mktmpdir("ruby-agent-framework-drift-") do |root|
      FileUtils.mkdir_p(File.join(root, "skills/example"))
      write_fixture_files(root, markdown)
      yield(root, File.join(root, "framework-drift.yml"))
    end
  end

  def write_fixture_files(root, markdown)
    File.write(File.join(root, "skills/example/SKILL.md"), markdown, encoding: "UTF-8")
    File.write(File.join(root, "framework-drift.yml"), registry_yaml, encoding: "UTF-8")
  end

  def run_audit(root, registry)
    Open3.capture3(
      RbConfig.ruby,
      File.join(ROOT_DIR, "scripts/audit_framework_drift.rb"),
      "--root",
      root,
      "--registry",
      registry,
      chdir: ROOT_DIR,
    )
  end

  it "rejects control character match from yaml" do
    registry = registry_yaml.sub(
      "match: '\\bupdate_attributes!?\\b'",
      "match: \"\\bupdate_attributes!?\\b\"",
    )

    with_fixture(<<~MARKDOWN) do |root, path|
      # Example

      ```ruby
      order.update(status: :paid)
      ```
    MARKDOWN
      File.write(path, registry, encoding: "UTF-8")
      stdout, stderr, status = run_audit(root, path)

      expect(status).not_to(be_success, stdout)
      expect(stderr).to(include("contains control characters"))
    end
  end

  it "detects deprecated api inside ruby code fence" do
    with_fixture(<<~MARKDOWN) do |root, registry|
      # Example

      ```ruby
      order.update_attributes!(status: :paid)
      ```
    MARKDOWN
      stdout, stderr, status = run_audit(root, registry)

      expect(status).not_to(be_success, stdout)
      expect(stderr).to(include("rails-update-attributes"))
      expect(stderr).to(include("skills/example/SKILL.md:4"))
    end
  end

  it "detects deprecated api inside rb code fence" do
    with_fixture(<<~MARKDOWN) do |root, registry|
      # Example

      ```rb
      order.update_attributes(status: :paid)
      ```
    MARKDOWN
      stdout, stderr, status = run_audit(root, registry)

      expect(status).not_to(be_success, stdout)
      expect(stderr).to(include("rails-update-attributes"))
      expect(stderr).to(include("skills/example/SKILL.md:4"))
    end
  end

  it "ignores deprecated api in prose" do
    with_fixture(<<~MARKDOWN) do |root, registry|
      # Example

      Historical guidance mentions update_attributes but contains no Ruby code block.
    MARKDOWN
      stdout, stderr, status = run_audit(root, registry)

      expect(status).to(be_success, "#{stdout}\n#{stderr}")
    end
  end

  it "validator gate is registered" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")
    manifest = File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8")

    expect(validator).to(include("scripts/audit_framework_drift.rb"))
    expect(manifest).to(include("framework-drift.yml"))
    expect(manifest).to(include("scripts/audit_framework_drift.rb"))
  end

  it "allows explicit in block suppression" do
    with_fixture(<<~MARKDOWN) do |root, registry|
      # Example

      ```ruby
      # framework-drift: allow rails-update-attributes historical migration example
      order.update_attributes!(status: :paid)
      ```
    MARKDOWN
      stdout, stderr, status = run_audit(root, registry)

      expect(status).to(be_success, "#{stdout}\n#{stderr}")
    end
  end

  # The committed registry must detect each entry's own example inside a
  # Ruby fence. A YAML-escaping mistake (e.g. '\\b' in single quotes) once
  # made every entry match nothing while the audit still passed.
  it "committed registry detects every entry example" do
    require "yaml"
    entries = YAML.safe_load_file(File.join(ROOT_DIR, "framework-drift.yml")).fetch("entries")
    fences = entries.values.map { |entry| "```ruby\n#{entry.fetch('example')}\n```\n" }.join("\n")

    with_fixture(fences) do |root, _fixture_registry|
      stdout, stderr, status = run_audit(root, File.join(ROOT_DIR, "framework-drift.yml"))

      expect(status).not_to(be_success, stdout)
      entries.each_key { |id| expect(stderr).to(include("framework drift #{id} ")) }
    end
  end

  it "rejects entry whose match cannot match its example" do
    # Block form: a replacement string would collapse the doubled backslash.
    registry = registry_yaml.sub("match: '\\bupdate_attributes!?\\b'") do
      "match: '\\\\bupdate_attributes!?'"
    end

    with_fixture("# Example\n") do |root, path|
      File.write(path, registry, encoding: "UTF-8")
      stdout, stderr, status = run_audit(root, path)

      expect(status).not_to(be_success, stdout)
      expect(stderr).to(include("does not match its example"))
    end
  end

  it "detects ruby4 removed cgi but allows cgi escape" do
    with_fixture(<<~MARKDOWN) do |root, _|
      # Example

      ```ruby
      require "cgi/escape"
      CGI.escape("a b")
      ```
    MARKDOWN
      stdout, stderr, status = run_audit(root, File.join(ROOT_DIR, "framework-drift.yml"))

      expect(status).to(be_success, "#{stdout}\n#{stderr}")
    end

    with_fixture(<<~MARKDOWN) do |root, _|
      # Example

      ```ruby
      require "cgi"
      ```
    MARKDOWN
      stdout, stderr, status = run_audit(root, File.join(ROOT_DIR, "framework-drift.yml"))

      expect(status).not_to(be_success, stdout)
      expect(stderr).to(include("ruby-cgi-full-library"))
    end
  end
end
