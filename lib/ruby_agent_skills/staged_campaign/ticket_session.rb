# frozen_string_literal: true

require "fileutils"
require "json"
require "time"

require_relative "support"

module RubyAgentSkills
  # One ticket = one fresh session: seed the workspace, write the ticket
  # prompt, capture or replay the agent's files, and abort the campaign
  # the moment a conversation artifact appears (the fresh-session
  # boundary is a harness property, not agent goodwill).
  class TicketSession
    include StagedCampaignSupport

    def initialize(root, options, recordings_root)
      @root = root
      @options = options
      @recordings_root = recordings_root
    end

    def run(ticket, session, session_root, seed_source)
      ticket_id = ticket.fetch("id")
      seed(seed_source, session)
      prompt_path = write_prompt(session_root, ticket_id, ticket)
      materialize(ticket_id, session, session_root, prompt_path)
      abort_on_artifacts(session)
      { "id" => ticket_id }
    end

    private

    def seed(source, destination)
      FileUtils.rm_rf(destination)
      FileUtils.mkdir_p(File.dirname(destination))
      FileUtils.cp_r(File.join(source, "."), destination)
      CARRYOVER_DENYLIST.each { |entry| FileUtils.rm_f(File.join(destination, entry)) }
      abort_on_artifacts(destination)
    end

    def write_prompt(session_root, ticket_id, ticket)
      prompt_path = File.join(session_root, "#{ticket_id}.prompt.md")
      File.write(prompt_path, ticket.fetch("prompt"), encoding: "UTF-8")
      prompt_path
    end

    def materialize(ticket_id, session, session_root, prompt_path)
      return capture(ticket_id, session, prompt_path) if @options[:capture_set]

      replay(ticket_id, session, session_root, prompt_path)
    end

    def capture(ticket_id, session, prompt_path)
      solutions = File.join(@options[:solutions], ticket_id)
      abort("missing solution #{solutions}") unless File.directory?(solutions)
      fingerprint = { "prompt_sha256" => Digest::SHA256.file(prompt_path).hexdigest,
                      "workspace" => workspace_manifest(session) }
      FileUtils.cp_r(File.join(solutions, "."), session)
      write_recording(ticket_id, fingerprint, solutions)
    end

    def write_recording(ticket_id, fingerprint, solutions)
      body = recording_body(ticket_id, fingerprint, solutions)
      dir = File.join(@recordings_root, @options[:capture_set].to_s)
      destination = File.join(dir, ticket_id, "baseline", "recording.json")
      FileUtils.mkdir_p(File.dirname(destination))
      File.write(destination, "#{JSON.pretty_generate(body)}\n", encoding: "UTF-8")
    end

    def recording_body(ticket_id, fingerprint, solutions)
      { "recording_schema_version" => RECORDING_SCHEMA_VERSION,
        "evaluation" => ticket_id,
        "configuration" => "baseline",
        "agent" => RECORDING_AGENT.dup,
        "recorded_at" => Time.now.utc.iso8601,
        "context_fingerprint" => fingerprint,
        "files" => gather_files(solutions) }
    end

    def replay(ticket_id, session, session_root, prompt_path)
      metadata = File.join(session_root, "#{ticket_id}.meta.json")
      env = ticket_env(ticket_id, session, prompt_path, metadata)
      adapter = [RbConfig.ruby, File.join(@root, "adapters", "recorded_agent.rb"),
                 @options[:recordings].to_s]
      adapter += ["--recordings-dir", @recordings_root] unless default_recordings_dir?
      abort("recorded agent failed for #{ticket_id}") unless system(env, *adapter, chdir: @root)
    end

    def default_recordings_dir?
      @recordings_root == File.join(@root, "agent-recordings")
    end

    def ticket_env(ticket_id, session, prompt_path, metadata)
      { "RUBY_AGENT_EVAL_ID" => ticket_id,
        "RUBY_AGENT_EVAL_PROMPT" => prompt_path,
        "RUBY_AGENT_WORKSPACE" => session,
        "RUBY_AGENT_SKILLS_ENABLED" => "false",
        "RUBY_AGENT_SKILL_MANIFEST" => File.join(@root, "skill-manifest.yml"),
        "RUBY_AGENT_METADATA_FILE" => metadata }
    end

    def abort_on_artifacts(session)
      artifacts = conversation_artifacts(session)
      return if artifacts.empty?

      names = artifacts.map { |path| File.basename(path) }.join(", ")
      abort("fresh-session boundary violated: #{names} must not appear in a session workspace")
    end
  end
end
