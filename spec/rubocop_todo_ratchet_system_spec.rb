# frozen_string_literal: true

require "open3"
require "rbconfig"
require "tmpdir"

RSpec.describe("RuboCopTodoRatchet") do
  let(:script_path) do
    File.expand_path("../scripts/audit_rubocop_todo_ratchet.rb", __dir__)
  end

  it "accepts an unchanged baseline" do
    with_repository do |root, base_sha|
      _stdout, stderr, status = run_audit(root, base_sha)

      expect(status).to(be_success, stderr)
    end
  end

  it "accepts removal of an existing exclusion" do
    with_repository do |root, base_sha|
      update_todo(root, baseline.sub("    - 'spec/legacy_spec.rb'\n", ""))

      _stdout, stderr, status = run_audit(root, base_sha)

      expect(status).to(be_success, stderr)
    end
  end

  it "rejects a new exclusion" do
    with_repository do |root, base_sha|
      update_todo(root, "#{baseline}    - 'lib/new_offense.rb'\n")

      stdout, stderr, status = run_audit(root, base_sha)

      expect(status).not_to(be_success, "#{stdout}\n#{stderr}")
    end
  end

  # rubocop:disable-next RSpec/ExampleLength
  it "rejects replacing an old exclusion with a new one" do
    with_repository do |root, base_sha|
      changed = baseline.sub("    - 'lib/legacy.rb'\n", "    - 'lib/new_offense.rb'\n")
      update_todo(root, changed)

      stdout, stderr, status = run_audit(root, base_sha)

      expect(status).not_to(be_success, "#{stdout}\n#{stderr}")
    end
  end

  it "allows explanatory comment additions" do
    with_repository do |root, base_sha|
      update_todo(root, "#{baseline}\n# Reviewed baseline ownership.\n")

      _stdout, stderr, status = run_audit(root, base_sha)

      expect(status).to(be_success, stderr)
    end
  end

  it "fails closed when the base commit is unavailable" do
    with_repository do |root, _base_sha|
      _stdout, stderr, status = run_audit(root, "ffffffffffffffffffffffffffffffffffffffff")

      expect(status).not_to(be_success, stderr)
    end
  end

  private

  def baseline
    <<~YAML
      Metrics/MethodLength:
        Exclude:
          - 'lib/legacy.rb'
          - 'spec/legacy_spec.rb'
    YAML
  end

  def with_repository
    Dir.mktmpdir do |root|
      git!(root, "init")
      git!(root, "checkout", "-b", "main")
      git!(root, "config", "user.name", "RuboCop Ratchet Test")
      git!(root, "config", "user.email", "ratchet-test@example.invalid")
      File.write(File.join(root, ".rubocop_todo.yml"), baseline)
      git!(root, "add", ".rubocop_todo.yml")
      git!(root, "commit", "-m", "baseline")
      base_sha = git!(root, "rev-parse", "HEAD").strip

      yield(root, base_sha)
    end
  end

  def update_todo(root, content)
    File.write(File.join(root, ".rubocop_todo.yml"), content)
    git!(root, "add", ".rubocop_todo.yml")
    git!(root, "commit", "-m", "change baseline")
  end

  def run_audit(root, base_sha)
    Open3.capture3(RbConfig.ruby, script_path, base_sha, chdir: root)
  end

  def git!(root, *args)
    stdout, stderr, status = Open3.capture3("git", *args, chdir: root)
    raise(StandardError, "#{args.join(' ')} failed: #{stdout}\n#{stderr}") unless status.success?

    stdout
  end
end
