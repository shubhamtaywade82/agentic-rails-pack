# frozen_string_literal: true

require "fileutils"
require "open3"
require "pathname"
require "tmpdir"

module RubyAgentSkills
  # Runs a fixture's original test file against an agent's workspace.
  #
  # The workspace copy of the test file is agent-editable, so grading with it
  # lets an agent pass by weakening assertions. This copies the workspace to a
  # scratch directory, restores the fixture's test file at its original
  # relative path (so `require_relative "../lib/..."` still resolves), and
  # runs it there. The agent's own workspace is never modified.
  #
  # Restoring the original test only protects the functional check. The
  # workspace copy still decides whether the agent's own `tests` check passes,
  # so `test_weakened` reports whether that copy dropped or altered any original
  # line. Extending the file is allowed; weakening it is not.
  #
  # `support_paths` lists other fixture files the verdict depends on: a bootable
  # application's Gemfile, Gemfile.lock, config/ and test helper. They are
  # restored from the pristine fixture too, so an agent cannot change how the
  # application boots to make the contract pass. Implementation seams are never
  # listed here, because they are what the agent is graded on.
  #
  # `bundled: true` runs the test under `bundle exec` with the fixture's own
  # Gemfile. Plain fixtures keep running under the bare interpreter.
  module FixtureTestRun
    Result = Struct.new(
      :stdout, :stderr, :status, :test_modified, :test_weakened, keyword_init: true
    ) do
      def success?
        status.success?
      end

      def output
        stdout + stderr
      end
    end

    # True when every non-blank line of the pristine test appears in the
    # submitted test, in the same order. Added tests, assertions and setup keep
    # the original contract. Removing, editing or reordering an original line
    # does not. Lines are compared after stripping surrounding whitespace only.
    def self.preserves_pristine?(pristine_text, submitted_text)
      original = pristine_text.each_line.map(&:strip).reject(&:empty?)
      matched = 0
      submitted_text.each_line do |line|
        break if matched == original.length

        matched += 1 if line.strip == original[matched]
      end
      matched == original.length
    end

    # Registry paths are committed, but they are deleted and copied inside a
    # scratch directory, so anything that could resolve outside it is refused.
    def self.safe_relative!(relative)
      path = relative.to_s
      escapes = path.empty? || Pathname.new(path).absolute? || path.split("/").include?("..")
      raise ArgumentError, "unsafe fixture path: #{relative.inspect}" if escapes

      path
    end

    # The interpreter invocation for one test file. Bundled fixtures resolve
    # their gems through the Gemfile in the directory the command runs from.
    def self.command(test_file:, bundled:)
      return ["ruby", "-Ilib", test_file] unless bundled

      ["bundle", "exec", "ruby", "-Ilib", test_file]
    end

    # Runs one test file in `dir` and returns [stdout, stderr, status].
    def self.execute(dir:, test_file:, bundled: false)
      env = {}
      if bundled
        gemfile = File.join(dir, "Gemfile")
        raise ArgumentError, "bundled fixture has no Gemfile in #{dir}" unless File.file?(gemfile)

        env["BUNDLE_GEMFILE"] = gemfile
      end
      Open3.capture3(env, *command(test_file: test_file, bundled: bundled), chdir: dir)
    end

    def self.restore_pristine(fixture_root:, scratch:, paths:)
      paths.each do |relative|
        source = File.join(fixture_root, relative)
        target = File.join(scratch, relative)
        FileUtils.rm_rf(target)
        next unless File.exist?(source)

        FileUtils.mkdir_p(File.dirname(target))
        FileUtils.cp_r(source, target)
      end
    end

    def self.call(workspace:, fixture_root:, test_file:, support_paths: [], bundled: false)
      paths = [test_file, *support_paths].map { |relative| safe_relative!(relative) }
      pristine = File.join(fixture_root, test_file)
      raise ArgumentError, "fixture test file not found: #{pristine}" unless File.file?(pristine)

      pristine_text = File.binread(pristine)
      submitted = File.join(workspace, test_file)
      submitted_text = File.file?(submitted) ? File.binread(submitted) : nil
      modified = submitted_text.nil? || submitted_text != pristine_text
      weakened = submitted_text.nil? || !preserves_pristine?(pristine_text, submitted_text)

      Dir.mktmpdir("ruby-agent-fixture-test-") do |scratch|
        FileUtils.cp_r(File.join(workspace, "."), scratch)
        restore_pristine(fixture_root: fixture_root, scratch: scratch, paths: paths)

        stdout, stderr, status = execute(dir: scratch, test_file: test_file, bundled: bundled)
        Result.new(
          stdout: stdout, stderr: stderr, status: status,
          test_modified: modified, test_weakened: weakened
        )
      end
    end
  end
end
