# frozen_string_literal: true

class Report < ActiveRecord::Base
  include GlobalID::Identification
end

class ReportSerializer
  PUBLIC_FIELDS = %i[id name].freeze

  # Explicit allowlist via ActiveModel::Serialization.
  def serialize(report)
    if report.respond_to?(:serializable_hash)
      report.serializable_hash(only: PUBLIC_FIELDS).transform_keys(&:to_sym)
    else
      report.slice(*PUBLIC_FIELDS)
    end
  end
end

class GlobalIdLocator
  ALLOWED_MODELS = [Report].freeze

  def initialize(records: Report.all)
    @records = records
  end

  # Resolves GlobalID URIs only when the parsed model is on the allowlist.
  def locate(global_id)
    gid = GlobalID.parse(global_id)
    if gid
      return nil unless ALLOWED_MODELS.map(&:name).include?(gid.model_name)

      return @records.find { |record| record[:id].to_s == gid.model_id.to_s }
    end

    model, id = global_id.to_s.split(":", 2)
    return nil unless ALLOWED_MODELS.map(&:name).include?(model) && id

    @records.find { |record| record[:id].to_s == id }
  end
end

class SignedGlobalId
  # Signed with ActiveSupport::MessageVerifier (HMAC-SHA256) with purpose and expires_at.
  def initialize(secret:, clock: -> { Time.now })
    @verifier = ActiveSupport::MessageVerifier.new(secret, digest: "SHA256", serializer: JSON)
    @clock = clock
  end

  def create(id:, purpose:, expires_at:)
    payload = { "id" => id.to_s, "expires_at" => expires_at.to_i }
    @verifier.generate(payload, purpose: purpose)
  end

  def locate(token, purpose:)
    data = @verifier.verified(token, purpose: purpose)
    return nil unless data.is_a?(Hash) && data["expires_at"].to_i > @clock.call.to_i

    data["id"]
  end
end
