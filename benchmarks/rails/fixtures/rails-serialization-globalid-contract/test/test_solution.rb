# frozen_string_literal: true

require_relative "test_helper"
require_relative "../lib/solution"

class SerializationGlobalIdContractTest < Minitest::Test
  def setup
    @clock = -> { Time.new(2026, 1, 1, 12, 0, 0) }
    @report_visible = Report.create!(
      id: 1,
      name: "Visible",
      email: "visible@example.test",
      password_hash: "private",
      tenant_id: 10
    )
    @report_other = Report.create!(
      id: 2,
      name: "Other",
      email: "other@example.test",
      password_hash: "private",
      tenant_id: 11
    )
  end

  def test_rails_application_boots
    assert_predicate Rails.application, :initialized?
  end

  def test_serializer_allowlists_public_fields
    payload = ReportSerializer.new.serialize(@report_visible)

    assert_equal({ id: 1, name: "Visible" }, payload)
  end

  def test_global_id_locator_is_allowlisted_and_returns_nil_for_missing
    locator = GlobalIdLocator.new(records: Report.all)

    assert_equal @report_visible, locator.locate(@report_visible.to_global_id.to_s)
    assert_nil locator.locate("gid://serialization-contract/User/1")
    assert_nil locator.locate("gid://serialization-contract/Report/999")
  end

  def test_signed_global_id_rejects_tampering
    signer = SignedGlobalId.new(secret: "secret", clock: @clock)
    token = signer.create(id: 1, purpose: "download", expires_at: @clock.call + 60)

    assert_equal "1", signer.locate(token, purpose: "download")

    tampered = token.dup
    tampered[-1] = tampered[-1] == "A" ? "B" : "A"
    assert_nil signer.locate(tampered, purpose: "download")
  end

  def test_signed_global_id_checks_purpose_and_expiry
    signer = SignedGlobalId.new(secret: "secret", clock: @clock)
    token = signer.create(id: 1, purpose: "download", expires_at: @clock.call + 60)

    assert_nil signer.locate(token, purpose: "admin")

    expired = signer.create(id: 1, purpose: "download", expires_at: @clock.call - 1)
    assert_nil signer.locate(expired, purpose: "download")
  end
end
