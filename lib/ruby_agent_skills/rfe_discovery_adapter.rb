# frozen_string_literal: true

require "json"
require "net/http"
require "open3"
require "uri"

module RubyAgentSkills
  # RFE discovery adapter (PROGRAM §5.2 / SPEC §9.1). Primary transport is MCP
  # stdio to the globally installed `rfe-mcp`; tools are enumerated at runtime
  # via `tools/list` and are never hardcoded. Loopback HTTP fallback and the
  # FeatureGraph -> TaskImpactReport mapping are subsequent slices.
  class RfeDiscoveryAdapter
    attr_reader :command

    def initialize(command = "rfe-mcp")
      @command = command
    end

    def available?
      _out, _err, status = Open3.capture3("which", command)
      status.success?
    end

    # Returns the array of tool descriptors reported by `tools/list`.
    # Each entry is the raw MCP tool object (name, description, inputSchema).
    def introspect_tools
      raise "rfe-mcp not available" unless available?

      Open3.popen3(command) do |stdin, stdout, _stderr, wait|
        stdin.puts(JSON.generate(jsonrpc: "2.0", id: 1, method: "initialize",
                                params: { protocolVersion: "2024-11-05", capabilities: {},
                                          clientInfo: { name: "rails-pack", version: "0.1" } }))
        stdin.puts(JSON.generate(jsonrpc: "2.0", method: "notifications/initialized"))
        stdin.puts(JSON.generate(jsonrpc: "2.0", id: 2, method: "tools/list", params: {}))
        stdin.close

        tools = []
        stdout.each_line do |line|
          line = line.strip
          next if line.empty?
          msg = JSON.parse(line)
          next unless msg.is_a?(Hash) && msg["id"] == 2
          tools = msg.dig("result", "tools") || []
          break
        end
        wait.value
        tools
      end
    end

    def tool_names
      introspect_tools.map { |t| t["name"] }
    end

    # --- Loopback HTTP fallback (127.0.0.1:4310) ---
    # Returns the per-boot session token, or nil on failure.
    def session_token(base_url = "http://127.0.0.1:4310")
      uri = URI("#{base_url}/api/session")
      res = Net::HTTP.get_response(uri)
      return nil unless res.is_a?(Net::HTTPSuccess)
      JSON.parse(res.body)["token"]
    rescue StandardError
      nil
    end

    def list_repos(base_url = "http://127.0.0.1:4310", token = nil)
      token ||= session_token(base_url)
      uri = URI("#{base_url}/api/repos")
      req = Net::HTTP::Get.new(uri)
      req["X-RFE-Token"] = token if token
      req["Origin"] = base_url
      res = Net::HTTP.start(uri.hostname, uri.port) { |http| http.request(req) }
      return [] unless res.is_a?(Net::HTTPSuccess)
      JSON.parse(res.body)["repos"] || []
    rescue StandardError
      []
    end

    # Discovery-grade mapping of a FeatureGraph payload to a TaskImpactReport-shaped hash.
    # Provenance is marked discovery-grade; the kit owns risk/threshold authority.
    def map_to_task_impact(task_id:, stack:, graph:)
      paths = []
      (graph["nodes"] || graph[:nodes] || []).each do |node|
        f = node["file"] || node[:file]
        paths << f if f.is_a?(String) && !f.empty?
      end
      {
        "schemaVersion" => 1,
        "taskId" => task_id,
        "stack" => stack,
        "impact_paths" => paths.uniq,
        "risk" => "R2",
        "risk_hints" => ["discovery-grade: RFE FeatureGraph"],
        "provenance" => [{ "kind" => "rails_metadata", "confidence" => "inferred",
                           "source" => "rfe" }]
      }
    end
  end
end