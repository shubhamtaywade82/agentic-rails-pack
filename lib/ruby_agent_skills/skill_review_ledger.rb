# frozen_string_literal: true

require "time"

module RubyAgentSkills
  # Validation for the skill review ledger (skill-review-v1). The ledger is the
  # only persisted state the selector reads, so every malformed shape is
  # rejected here before any selection or recording happens.
  module SkillReviewLedger
    class Error < StandardError; end

    PROTOCOL = "skill-review-v1"
    SCHEMA_VERSION = 1
    UNIT_KEYS = %w[reviewedDigest lastReviewedAt status findings].freeze

    module_function

    def empty
      { "schemaVersion" => SCHEMA_VERSION, "reviewProtocol" => PROTOCOL, "units" => {} }
    end

    # Returns the ledger unchanged when it is well formed; raises Error otherwise.
    def validate!(ledger)
      validate_header!(ledger)
      ledger["units"].each { |id, unit| validate_unit!(id, unit) }
      ledger
    end

    def valid_findings?(value)
      value.is_a?(Integer) && value >= 0
    end

    def validate_header!(ledger)
      raise Error, "ledger must be a mapping" unless ledger.is_a?(Hash)

      unless ledger["schemaVersion"] == SCHEMA_VERSION
        raise Error, "ledger schemaVersion must be #{SCHEMA_VERSION}"
      end
      unless ledger["reviewProtocol"] == PROTOCOL
        raise Error, "ledger reviewProtocol must be #{PROTOCOL}"
      end
      raise Error, "ledger units must be a mapping" unless ledger["units"].is_a?(Hash)
    end

    def validate_unit!(id, unit)
      raise Error, "ledger unit #{id} must be a mapping" unless unit.is_a?(Hash)

      missing = UNIT_KEYS.reject { |key| unit.key?(key) }
      raise Error, "ledger unit #{id} is missing #{missing.join(', ')}" unless missing.empty?

      validate_unit_values!(id, unit)
      parse_time!(id, unit["lastReviewedAt"])
    end

    def validate_unit_values!(id, unit)
      label = "ledger unit #{id}"
      raise Error, "#{label} status must be reviewed" unless unit["status"] == "reviewed"

      unless unit["reviewedDigest"].is_a?(String)
        raise Error, "#{label} reviewedDigest must be a string"
      end
      return if valid_findings?(unit["findings"])

      raise Error, "#{label} findings must be a non-negative integer"
    end

    def parse_time!(id, value)
      Time.iso8601(value.to_s)
    rescue ArgumentError
      raise Error, "ledger unit #{id} lastReviewedAt must be an ISO 8601 timestamp"
    end
  end
end
