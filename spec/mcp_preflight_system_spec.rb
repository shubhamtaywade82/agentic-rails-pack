# frozen_string_literal: true

# Aggregates the mcp_preflight system specs, matching the Minitest entrypoint.
# Guard against loading them twice when RSpec already loaded the individual specs.
%w[
  mcp_preflight/protocol_system_spec
  mcp_preflight/discovery_system_spec
  mcp_preflight/policy_system_spec
  mcp_preflight/availability_system_spec
  mcp_preflight/safety_system_spec
  mcp_preflight/http_system_spec
].each do |relative|
  path = File.expand_path("#{relative}.rb", __dir__)
  loaded = RSpec.world.registered_example_group_files.any? { |file| File.expand_path(file) == path }
  require_relative(relative) unless loaded
end
