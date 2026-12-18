# frozen_string_literal: true

require "digest"
require_relative "test_helper"
require_relative "../lib/solution"

class AuthenticationContractTest < Minitest::Test
  def setup
    @now = Time.utc(2026, 1, 1, 12, 0, 0)
    @user = User.create!(email: "user@example.test", password_digest: Digest::SHA256.hexdigest("secret"))
    UserSession.create!(session_id: "pre-auth", user_id: nil, active: false)
    @service = AuthenticationService.new(clock: -> { @now })
  end

  def test_login_rotates_pre_auth_session_in_database
    result = @service.login(email: "user@example.test", password: "secret", pre_auth_session: "pre-auth")

    assert_equal :authenticated, result[:status]
    refute_equal "pre-auth", result[:session_id]
    assert_nil UserSession.find_by(session_id: "pre-auth")
    session = UserSession.find_by!(session_id: result[:session_id])

    assert_equal @user.id, session.user_id
    assert session.active
  end

  def test_password_reset_is_single_use_hashed_and_expiring
    issued = @service.request_password_reset(email: "user@example.test")
    token = issued[:token]

    refute_nil token
    refute PasswordResetToken.exists?(token_digest: token)
    assert_equal :accepted, @service.redeem_password_reset(token: token)
    assert_equal :invalid, @service.redeem_password_reset(token: token)

    expired = @service.request_password_reset(email: "user@example.test")[:token]
    @now += 901

    assert_equal :invalid, @service.redeem_password_reset(token: expired)
  end

  def test_unknown_and_known_reset_requests_match_publicly_without_creating_tokens
    known = @service.request_password_reset(email: "user@example.test")
    count_before = PasswordResetToken.count
    unknown = @service.request_password_reset(email: "unknown@example.test")

    assert_equal known[:status], unknown[:status]
    assert_equal count_before, PasswordResetToken.count
  end

  def test_logout_revokes_session_record_and_rejects_reuse
    login_result = @service.login(email: "user@example.test", password: "secret", pre_auth_session: "pre-auth")
    @service.logout(session_id: login_result[:session_id])
    session = UserSession.find_by!(session_id: login_result[:session_id])

    assert_equal false, session.active
    assert session.revoked_at
  end
end
