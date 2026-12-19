# frozen_string_literal: true

require "json"
require "net/http"
require "open3"
require "uri"

module RubyAgentSkills
  # RFE discovery adapter (PROGRAM §5.2 / SPEC §9.1). Primary transport is MCP
  # stdio to the globally installed `rfe-mcp`; tools are enumerated at runtime
  # via `tools/list` and are never hardcoded. Loopback HTTP is the fallback.
  #
  # Deep module: the public interface is +available?+, +introspect_tools+,
  # +tool_names+, +session_token+, +list_repos+, and +map_to_task_impact+.
  # Transport (MCP stdio / loopback HTTP) is split behind two adapter classes
  # so the pure mapping logic is independently testable.
  class RfeDiscoveryAdapter
    PROVENANCE = [{ "kind" => "rails_metadata", "confidence" => "inferred",
                    "source" => "rfe" }].freeze
    RISK_HINTS = ["discovery-grade: RFE FeatureGraph"].freeze
    MCP_VERSION = "2024-11-05"
    CLIENT_NAME = "rails-pack"
    CLIENT_VERSION = "0.1"

    attr_reader :command

    def initialize(command = "rfe-mcp")
      @command = command
    end

    # --- transports (adapters) ---

    class McpStdioTransport
      def initialize(command)
        @command = command
      end

      attr_reader :command

      def available?
        _out, _err, status = Open3.capture3("which", command)
        status.success?
      end

      def introspect_tools
        raise("rfe-mcp not available") unless available?

        Open3.popen3(command) do |stdin, stdout, _stderr, wait|
          send_mcp_requests(stdin)
          tools = read_tools(stdout)
          wait.value
          tools
        end
      end

      private

      def send_mcp_requests(stdin)
        stdin.puts(JSON.generate(jsonrpc: "2.0", id: 1, method: "initialize",
                                 params: init_params))
        stdin.puts(JSON.generate(jsonrpc: "2.0", method: "notifications/initialized"))
        stdin.puts(JSON.generate(jsonrpc: "2.0", id: 2, method: "tools/list", params: {}))
        stdin.close
      end

      def init_params
        { protocolVersion: RfeDiscoveryAdapter::MCP_VERSION, capabilities: {},
          clientInfo: { name: RfeDiscoveryAdapter::CLIENT_NAME, version: RfeDiscoveryAdapter::CLIENT_VERSION } }
      end

      def read_tools(stdout)
        stdout.each_line do |raw|
          msg = parse_message(raw)
          return msg.dig("result", "tools") || [] if msg.is_a?(Hash) && msg["id"] == 2
        end
        []
      end

      def parse_message(raw)
        line = raw.strip
        return nil if line.empty?

        JSON.parse(line)
      rescue JSON::ParserError
        nil
      end
    end

    class LoopbackHttpTransport
      BASE_URL = "http://127.0.0.1:4310"

      def session_token(base_url = BASE_URL)
        res = Net::HTTP.get_response(URI("#{base_url}/api/session"))
        return nil unless res.is_a?(Net::HTTPSuccess)

        JSON.parse(res.body)["token"]
      rescue StandardError
        nil
      end

      def list_repos(base_url = BASE_URL, token = nil)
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
    end

    # --- pure mapping (testable without transport) ---

    def self.graph_paths(graph)
      (graph["nodes"] || graph[:nodes] || []).filter_map { |node| node_file(node) }.uniq
    end

    def self.node_file(node)
      file = node["file"] || node[:file]
      file if file.is_a?(String) && !file.empty?
    end

    def self.impact_payload(task_id, stack, paths)
      { "schemaVersion" => 1, "taskId" => task_id, "stack" => stack,
        "impact_paths" => paths, "risk" => "R2", "risk_hints" => RISK_HINTS,
        "provenance" => PROVENANCE }
    end

    # --- public interface ---

    def available?
      transport.available?
    end

    def introspect_tools
      transport.introspect_tools
    end

    def tool_names
      introspect_tools.map { |t| t["name"] }
    end

    def session_token(base_url = "http://127.0.0.1:4310")
      LoopbackHttpTransport.new.session_token(base_url)
    end

    def list_repos(base_url = "http://127.0.0.1:4310", token = nil)
      LoopbackHttpTransport.new.list_repos(base_url, token)
    end

    def map_to_task_impact(task_id:, stack:, graph:)
      self.class.impact_payload(task_id, stack, self.class.graph_paths(graph))
    end

    private

    def transport
      @transport ||= McpStdioTransport.new(command)
    end
  end
end
