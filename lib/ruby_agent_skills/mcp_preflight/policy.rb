# frozen_string_literal: true

require "yaml"
require_relative "policy_validator"

module RubyAgentSkills
  module MCPPreflight
    class Policy
      ENVIRONMENTS = %w[development test staging production].freeze
      HARD_DENY = %w[production_access credential_export].freeze
      PROFILE_FIELDS = %w[allow require_approval deny].freeze

      def initialize(path)
        @data = YAML.safe_load(
          File.read(path, encoding: "UTF-8"),
          permitted_classes: [],
          aliases: false
        )
        PolicyValidator.new(@data).validate!
      rescue Psych::Exception => e
        raise Error.new("invalid_policy", e.message)
      rescue Errno::ENOENT => e
        raise Error.new("policy_not_found", e.message)
      end

      def evaluate(server:, tool:, profile:, environment:, isolated:)
        validate_environment(environment)
        return deny("production environment is blocked by policy") if environment == "production"

        selected = @data.fetch("profiles").fetch(profile) do
          raise Error.new("unknown_profile", "unknown MCP permission profile: #{profile}")
        end
        capability = capability_for(server, tool)
        return deny("tool is unclassified; add a trusted mapping") unless capability

        evaluate_capability(capability, selected, profile, isolated)
      end

      private

      def expandable_alias?(capability)
        @data.fetch("capability_aliases", {}).key?(capability) && !profile_references?(capability)
      end

      def profile_references?(name)
        @data.fetch("profiles", {}).any? do |_profile_name, profile|
          PROFILE_FIELDS.any? { |field| Array(profile[field]).include?(name) }
        end
      end

      def evaluate_alias(alias_name, profile, name, isolated)
        decisions = Array(@data.fetch("capability_aliases").fetch(alias_name)).map do |member|
          evaluate_capability(member, profile, name, isolated)
        end
        decisions.find { |decision| decision[:decision] == "denied" } ||
          decisions.find { |decision| decision[:decision] == "approval_required" } ||
          allowed(alias_name, name)
      end

      def validate_environment(environment)
        return if ENVIRONMENTS.include?(environment)

        message = "environment must be development, test, staging, or production"
        raise Error.new("unknown_environment", message)
      end

      def capability_for(server, tool)
        @data.fetch("servers", {}).dig(server, "tools", tool)
      end

      def evaluate_capability(capability, profile, name, isolated)
        return evaluate_alias(capability, profile, name, isolated) if expandable_alias?(capability)

        return deny("#{capability} is an unconditional deny") if HARD_DENY.include?(capability)
        return isolation_denial(capability) unless isolated?(capability, isolated)

        profile_decision(capability, profile, name)
      end

      def isolation_denial(capability)
        deny("#{capability} requires an isolated environment", capability)
      end

      def profile_decision(capability, profile, name)
        if profile_denies?(profile, capability)
          return deny("#{capability} is denied by profile #{name}", capability)
        end
        return approval(capability) if approval_required?(profile, capability)
        return allowed(capability, name) if profile_allows?(profile, capability)

        deny("#{capability} is not allowed by profile #{name}", capability)
      end

      def profile_denies?(profile, capability)
        Array(profile["deny"]).include?(capability)
      end

      def approval_required?(profile, capability)
        Array(profile["require_approval"]).include?(capability)
      end

      def profile_allows?(profile, capability)
        Array(profile["allow"]).include?(capability)
      end

      def isolated?(capability, isolated)
        required = @data.fetch("defaults").fetch("isolated_capabilities")
        !required.include?(capability) || isolated
      end

      def deny(reason, capability = nil)
        { decision: "denied", capability: capability, reason: reason }
      end

      def approval(capability)
        {
          decision: "approval_required",
          capability: capability,
          reason: "#{capability} requires explicit human approval before invocation"
        }
      end

      def allowed(capability, profile)
        {
          decision: "allowed",
          capability: capability,
          reason: "#{capability} is allowed by profile #{profile}"
        }
      end
    end
  end
end
