# frozen_string_literal: true

require "digest"

module RubyAgentSkills
  # Shared vocabulary for the staged harness: what a session may never
  # carry, how a workspace is fingerprinted for recorded-agent replay,
  # and how solution directories are gathered for capture.
  module StagedCampaignSupport
    CONVERSATION_PATTERNS = %w[conversation transcript chat-log session-log].freeze
    CARRYOVER_DENYLIST = %w[.ruby-agent-eval agent-metadata.json].freeze
    RECORDING_SCHEMA_VERSION = 1
    RECORDING_AGENT = { "provider" => "z.ai", "model" => "GLM",
                        "model_version" => nil, "tool_mode" => "cli-file-editing" }.freeze

    module_function

    def conversation_artifacts(directory)
      Dir.glob(File.join(directory, "**", "*"), File::FNM_DOTMATCH).select do |path|
        next false unless File.file?(path)

        relative = path.delete_prefix(directory + File::SEPARATOR)
        CONVERSATION_PATTERNS.any? { |marker| relative.include?(marker) }
      end
    end

    def workspace_manifest(directory)
      Dir.glob(File.join(directory, "**", "*"), File::FNM_DOTMATCH).to_h do |path|
        next [nil, nil] unless File.file?(path)

        relative = path.delete_prefix(directory + File::SEPARATOR)
        next [nil, nil] if CARRYOVER_DENYLIST.include?(relative.split(File::SEPARATOR).first)

        [relative, Digest::SHA256.file(path).hexdigest]
      end.compact
    end

    def gather_files(directory)
      Dir.glob(File.join(directory, "**", "*"), File::FNM_DOTMATCH)
         .select { |path| File.file?(path) }.sort.to_h do |path|
        [path.delete_prefix(directory + File::SEPARATOR), File.read(path, encoding: "UTF-8")]
      end
    end
  end
end
