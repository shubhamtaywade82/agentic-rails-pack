# frozen_string_literal: true

require "fileutils"
require "json"
require "open3"
require "tmpdir"
require "yaml"
require "time"
require_relative "skill_pack"
require_relative "runtime_profile"

module RubyAgentSkills
  class EvalRunner
    class Error < StandardError; end

    DEFAULT_TIMEOUT = 900

    attr_reader :root

    def initialize(root:)
      @root = File.expand_path(root)
    end

    def evaluation_files
      Dir[File.join(root, "evals", "**", "*.yml")]
    end

    def evaluations
      evaluation_files.filter_map { |path| load_evaluation(path) }
    end

    def find(id)
      found = evaluations.find { |evaluation| evaluation["id"].to_s == id }
      raise Error, "evaluation not found: #{id}" unless found

      found
    end

    def packet(id)
      evaluation = find(id)

      {
        "protocol_version" => 1,
        "evaluation" => evaluation.fetch("id"),
        "title" => evaluation.fetch("title"),
        "category" => evaluation.fetch("category"),
        "source" => evaluation.fetch("source"),
        "skills" => evaluation.fetch("skills", []),
        "patterns" => evaluation.fetch("patterns", []),
        "prompt" => evaluation.fetch("prompt"),
        "constraints" => evaluation.fetch("constraints", {}),
        "checks" => evaluation.fetch("checks", []),
        "cases" => evaluation.fetch("cases", [])
      }
    end

    def write_packet(id, output:)
      FileUtils.mkdir_p(File.dirname(File.expand_path(output)))
      File.write(output, "#{JSON.pretty_generate(packet(id))}\n", encoding: "UTF-8")
      output
    end

    def run(id:, workspace:, agent_command:, verify_command: nil, output: nil,
            timeout: DEFAULT_TIMEOUT, skills_enabled: false)
      evaluation = find(id)
      source_workspace = File.expand_path(workspace)
      unless Dir.exist?(source_workspace)
        raise Error, "workspace does not exist: #{source_workspace}"
      end

      result = base_result(evaluation, agent_command, verify_command, skills_enabled)

      run_in_temp_workspace(
        source_workspace: source_workspace,
        evaluation: evaluation,
        result: result,
        agent_command: agent_command,
        verify_command: verify_command,
        timeout: timeout,
        skills_enabled: skills_enabled
      )

      result["completed_at"] = Time.now.utc.iso8601
      result["overall"] = overall_status(result)
      write_result(output, result) if output
      result
    end

    private

    def safe_load(path)
      YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [], aliases: false)
    rescue Psych::Exception => e
      raise Error, "invalid evaluation YAML #{path}: #{e.message}"
    end

    def load_evaluation(path)
      data = safe_load(path)
      # A non-mapping eval YAML (list, string, empty document) has no "id";
      # skip it with a report instead of crashing discovery, mirroring
      # scripts/validate_evals.rb.
      return warn_skip(path) unless data.is_a?(Hash)

      data["__path"] = path.delete_prefix("#{root}/") if path.start_with?("#{root}/")
      data
    end

    def warn_skip(path)
      relative = path.delete_prefix("#{root}/")
      warn "eval_runner: skipping #{relative}: top-level value must be a mapping"
      nil
    end

    def base_result(evaluation, agent_command, verify_command, skills_enabled)
      {
        "protocol_version" => 1,
        "evaluation" => evaluation.fetch("id"),
        "title" => evaluation.fetch("title"),
        "configuration" => {
          "skills_enabled" => skills_enabled,
          "skills" => skills_enabled ? evaluation.fetch("skills", []) : [],
          "patterns" => skills_enabled ? evaluation.fetch("patterns", []) : []
        },
        "started_at" => Time.now.utc.iso8601,
        "agent" => {
          "command" => agent_command, "exit_code" => nil, "timed_out" => false,
          "stdout" => nil, "stderr" => nil, "duration_seconds" => nil
        },
        "verification" => {
          "configured" => !verify_command.to_s.strip.empty?, "command" => verify_command,
          "exit_code" => nil, "timed_out" => false, "stdout" => nil, "stderr" => nil,
          "duration_seconds" => nil
        },
        "patch" => { "git_repository" => false, "status" => nil, "diff_stat" => nil,
                     "diff" => nil },
        "checks" => evaluation.fetch("checks", []).to_h do |check|
          [check, { "status" => "not_evaluated" }]
        end
      }
    end

    def runner_env(evaluation, workspace, prompt_path, eval_path, result_path, skill_pack,
                   skills_enabled)
      {
        "RUBY_AGENT_EVAL_ID" => evaluation.fetch("id"),
        "RUBY_AGENT_EVAL_PROMPT" => prompt_path,
        "RUBY_AGENT_EVAL_FILE" => eval_path,
        "RUBY_AGENT_EVAL_RESULT_FILE" => result_path,
        "RUBY_AGENT_EVAL_ROOT" => root,
        "RUBY_AGENT_WORKSPACE" => workspace,
        "RUBY_AGENT_SKILLS_ENABLED" => skills_enabled ? "true" : "false",
        "RUBY_AGENT_SKILLS_DIR" => skill_pack.fetch("skills_dir"),
        "RUBY_AGENT_PATTERNS_DIR" => skill_pack.fetch("patterns_dir"),
        "RUBY_AGENT_SKILL_MANIFEST" => skill_pack.fetch("manifest"),
        "RUBY_AGENT_CONTEXT_FILE" => skill_pack.fetch("context"),
        "RUBY_AGENT_METADATA_FILE" => File.join(File.dirname(result_path), "agent-metadata.json")
      }
    end

    def run_in_temp_workspace(source_workspace:, evaluation:, result:, agent_command:,
                              verify_command:, timeout:, skills_enabled:)
      Dir.mktmpdir("ruby-agent-eval-") do |temp_dir|
        FileUtils.cp_r("#{source_workspace}/.", temp_dir)
        ensure_git_repository(temp_dir)
        metadata_dir = File.join(temp_dir, ".ruby-agent-eval")
        FileUtils.mkdir_p(metadata_dir)

        prompt_path, eval_path, result_path = write_evaluation_metadata(metadata_dir, evaluation)

        skill_pack, runtime_profile = materialize_skill_pack(
          evaluation: evaluation,
          workspace: temp_dir,
          skills_enabled: skills_enabled
        )
        compatibility = skill_pack.fetch("compatibility", {})
        result["runtime_profile"] = runtime_profile
        result["compatibility"] = compatibility
        result["configuration"]["runtime_profile"] = runtime_profile
        result["configuration"]["compatibility"] = compatibility
        result["context_metrics"] = initial_context_metrics(skill_pack)
        env = runner_env(evaluation, temp_dir, prompt_path, eval_path, result_path, skill_pack,
                         skills_enabled)
        run_command(agent_command, temp_dir, agent_env(env), timeout, result["agent"])
        run_git_snapshot(temp_dir, result["patch"])
        # Only the verifier may report check results.
        FileUtils.rm_f(result_path)

        if verify_command.to_s.strip != ""
          run_command(verify_command, temp_dir, env, timeout, result["verification"])
        end

        apply_verifier_result(result, result_path)
        apply_agent_metadata(result, env.fetch("RUBY_AGENT_METADATA_FILE"), temp_dir)
      end
    end

    def write_evaluation_metadata(metadata_dir, evaluation)
      prompt_path = File.join(metadata_dir, "prompt.md")
      eval_path = File.join(metadata_dir, "evaluation.yml")
      result_path = File.join(metadata_dir, "result.json")
      File.write(prompt_path, evaluation.fetch("prompt"), encoding: "UTF-8")
      File.write(eval_path, YAML.dump(evaluation.except("__path")), encoding: "UTF-8")
      [prompt_path, eval_path, result_path]
    end

    def materialize_skill_pack(evaluation:, workspace:, skills_enabled:)
      runtime_profile = RuntimeProfile.call(workspace)
      packer = SkillPack.new(root: root)
      skill_pack = if skills_enabled
                     packer.materialize(
                       evaluation: evaluation,
                       workspace: workspace,
                       runtime_profile: runtime_profile
                     )
                   else
                     packer.write_baseline_context(evaluation: evaluation, workspace: workspace)
                   end
      [skill_pack, runtime_profile]
    end

    # The agent does not receive the benchmark repository root: it holds the
    # verifier registries and reference implementations. nil unsets a value
    # inherited from the runner's own environment.
    def agent_env(env)
      env.merge("RUBY_AGENT_EVAL_ROOT" => nil)
    end

    def run_command(command, chdir, env, timeout, target)
      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      stdout = +""
      stderr = +""
      status = nil
      timed_out = false

      Open3.popen3(env, command, chdir: chdir) do |stdin, out, err, wait_thread|
        stdin.close
        # Drain both pipes concurrently (reader threads joined after the
        # process exits, mirroring change_verifier.rb): sequential blocking
        # reads can deadlock when a chatty child fills a pipe buffer while
        # the other pipe stays open. The Timeout below remains the backstop.
        readers = [drain_output(out, stdout), drain_output(err, stderr)]
        begin
          require "timeout"
          Timeout.timeout(timeout) do
            status = wait_thread.value
          end
        rescue Timeout::Error
          timed_out = true
          begin
            Process.kill("TERM", wait_thread.pid)
          rescue StandardError
            nil
          end
          begin
            Process.wait(wait_thread.pid)
          rescue StandardError
            nil
          end
        end
        readers.each { |reader| reader.join(5) }
      end

      target["exit_code"] = status&.exitstatus
      target["timed_out"] = timed_out
      target["stdout"] = utf8(stdout)
      target["stderr"] = utf8(stderr)
      target["duration_seconds"] = elapsed(started)
    end

    def drain_output(io, buffer)
      Thread.new do # rubocop:disable ThreadSafety/NewThread -- per-call readers, no shared state
        io.each_line { |line| buffer << line }
      rescue IOError
        nil
      end
    end

    # Captured process output carries Encoding.default_external, which is
    # US-ASCII whenever the runner has no UTF-8 locale (this sandbox has
    # none). An agent's diff or transcript containing a non-ASCII byte (an
    # em dash, a curly quote) then crashes JSON generation in write_result
    # even though the bytes are valid UTF-8. Re-tag them explicitly, and
    # scrub only if a capture genuinely is not valid UTF-8 (e.g. `--binary`
    # diff content).
    def utf8(string)
      retagged = string.dup.force_encoding("UTF-8")
      retagged.valid_encoding? ? retagged : retagged.scrub
    end

    def ensure_git_repository(workdir)
      return if Dir.exist?(File.join(workdir, ".git"))

      system("git", "-C", workdir, "init", "-q") or raise Error, "git init failed"
      system("git", "-C", workdir, "config", "user.email",
             "benchmark@ruby-agent-skills.local") or raise Error, "git config failed"
      system("git", "-C", workdir, "config", "user.name",
             "Ruby Agent Skills Benchmark") or raise Error, "git config failed"

      exclude = File.join(workdir, ".git", "info", "exclude")
      File.open(exclude, "a", encoding: "UTF-8") { |file| file.puts(".ruby-agent-eval/") }

      system("git", "-C", workdir, "add", "-A") or raise Error, "git add failed"
      system("git", "-C", workdir, "commit", "-qm",
             "benchmark baseline") or raise Error, "git baseline commit failed"
    end

    def run_git_snapshot(workdir, patch)
      return unless Dir.exist?(File.join(workdir, ".git"))

      patch["git_repository"] = true
      patch["status"] = utf8(Open3.capture2("git", "-C", workdir, "status", "--short").first)
      Open3.capture2("git", "-C", workdir, "add", "-N", "--", ".")
      patch["diff_stat"] = utf8(Open3.capture2("git", "-C", workdir, "diff", "--stat").first)
      patch["diff"] = utf8(Open3.capture2("git", "-C", workdir, "diff", "--binary").first)
    end

    def apply_verifier_result(result, result_path)
      return unless File.file?(result_path)

      parsed = JSON.parse(File.read(result_path, encoding: "UTF-8"))
      checks = parsed.fetch("checks", {})
      checks.each do |name, value|
        next unless result["checks"].key?(name)

        result["checks"][name] = value.is_a?(Hash) ? value : { "status" => value.to_s }
      end
      result["verification"]["reported_result"] = parsed.fetch("metadata", {})
    rescue JSON::ParserError => e
      result["verification"]["reported_result_error"] = "invalid verifier JSON: #{e.message}"
    end

    def apply_agent_metadata(result, metadata_path, workdir = nil)
      return unless File.file?(metadata_path)

      metadata = JSON.parse(File.read(metadata_path, encoding: "UTF-8"))
      result["agent"]["metadata"] = metadata
      update_unused_context!(result.fetch("context_metrics"), metadata, workdir)
    rescue JSON::ParserError => e
      result["agent"]["metadata_error"] = "invalid agent metadata JSON: #{e.message}"
    end

    def initial_context_metrics(skill_pack)
      metrics = skill_pack.fetch("context_metrics", {}).dup
      metrics["unused_context"] = {
        "observed" => false,
        "unused_skills" => nil,
        "unused_references" => nil,
        "unused_tokens" => nil
      }
      metrics
    end

    def update_unused_context!(metrics, metadata, workdir)
      return unless metadata.key?("used_skills") || metadata.key?("used_references")

      used_skills = Array(metadata["used_skills"]).map(&:to_s)
      used_refs = Array(metadata["used_references"]).map(&:to_s)
      unused_skill_paths = select_unused_paths(metrics.fetch("skill_paths", []), used_skills,
                                               by_skill: true)
      unused_ref_paths = select_unused_paths(metrics.fetch("reference_paths", []), used_refs,
                                             by_skill: false)
      metrics["unused_context"] = {
        "observed" => true,
        "unused_skills" => unused_skill_paths.length,
        "unused_references" => unused_ref_paths.length,
        "unused_tokens" => sum_tokens(workdir, unused_skill_paths + unused_ref_paths)
      }
    end

    def select_unused_paths(paths, used, by_skill:)
      paths.reject do |path|
        used.any? do |entry|
          by_skill ? File.basename(File.dirname(path)) == entry : path == entry || File.basename(path) == File.basename(entry)
        end
      end
    end

    def sum_tokens(workdir, relative_paths)
      return 0 if workdir.nil?

      relative_paths.sum do |rel|
        full = File.join(workdir, rel)
        File.file?(full) ? (File.size(full) / 4.0).ceil : 0
      end
    end

    def overall_status(result)
      statuses = result["checks"].values.map { |value| value.fetch("status", "not_evaluated") }
      return "failed" if result["agent"]["timed_out"] || result["verification"]["timed_out"]
      return "failed" if result["agent"]["exit_code"] && result["agent"]["exit_code"] != 0
      if result["verification"]["exit_code"] && result["verification"]["exit_code"] != 0
        return "failed"
      end
      return "failed" if statuses.include?("fail")
      return "passed" if statuses.any? && statuses.none?("not_evaluated")

      "incomplete"
    end

    def write_result(output, result)
      FileUtils.mkdir_p(File.dirname(File.expand_path(output)))
      File.write(output, "#{JSON.pretty_generate(result)}\n", encoding: "UTF-8")
    end

    def elapsed(started)
      (Process.clock_gettime(Process::CLOCK_MONOTONIC) - started).round(3)
    end
  end
end
