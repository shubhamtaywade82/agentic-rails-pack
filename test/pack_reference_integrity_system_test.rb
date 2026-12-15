# frozen_string_literal: true

require "minitest/autorun"
require "open3"
require "tmpdir"
require "fileutils"

# ENF-10 (NEMESIS_PROGRAM): the pack reference integrity audit keeps
# prompt-layer knowledge free of restated pack-owned command data. These
# tests pin the shipped corpus clean and the flagger's behaviour on
# fixtures: restated argv is flagged, pack references are not, and an
# exempt template must carry its visible marker.
class PackReferenceIntegritySystemTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  AUDIT = File.join(ROOT, "scripts", "audit_pack_reference_integrity.rb")

  def run_audit(root)
    out, _err, status = Open3.capture3("ruby", AUDIT, "--root", root)
    { out: out, status: status }
  end

  def write_skill(root, relative, text)
    path = File.join(root, relative)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, text)
  end

  def test_shipped_skills_and_patterns_pass_the_audit
    result = run_audit(ROOT)

    assert_predicate result[:status], :success?
    assert_includes result[:out], "Pack reference integrity audit passed."
  end

  def test_flags_restated_pack_argv
    Dir.mktmpdir do |root|
      write_skill(root, "skills/demo/SKILL.md", "Run `bundle exec rubocop` before commit.\n")
      result = run_audit(root)

      refute_predicate result[:status], :success?
      assert_includes result[:out], "skills/demo/SKILL.md:1"
      assert_includes result[:out], "restates pack-owned command data"
    end
  end

  def test_pack_references_are_clean
    Dir.mktmpdir do |root|
      write_skill(root, "skills/demo/SKILL.md",
                  "Run the pack lint command (`agentic-rails-pack#commands.lint`).\n")
      result = run_audit(root)

      assert_predicate result[:status], :success?
    end
  end

  def test_exempt_template_requires_its_marker
    Dir.mktmpdir do |root|
      relative = "skills/rails-quality-gate/references/gate-script-template.md"
      write_skill(root, relative, "# Gate Script Template\n\nbundle exec rubocop\n")
      result = run_audit(root)

      refute_predicate result[:status], :success?
      assert_includes result[:out], "missing its cd04-exempt marker comment"
    end
  end

  def test_exempt_template_with_marker_is_skipped
    Dir.mktmpdir do |root|
      relative = "skills/rails-quality-gate/references/gate-script-template.md"
      write_skill(root, relative, "<!-- cd04-exempt: generated template -->\nbundle exec rubocop\n")
      result = run_audit(root)

      assert_predicate result[:status], :success?
    end
  end
end
