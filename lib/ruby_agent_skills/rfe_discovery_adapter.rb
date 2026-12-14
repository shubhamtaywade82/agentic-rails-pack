# frozen_string_literal: true

require "json"
require "open3"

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
  end
end