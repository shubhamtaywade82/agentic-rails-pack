# frozen_string_literal: true

require "digest"
require "openssl"
require "securerandom"

class User < ActiveRecord::Base
end

class UserSession < ActiveRecord::Base
end

class PasswordResetToken < ActiveRecord::Base
end

class AuthenticationService
  RESET_TTL_SECONDS = 900

  def initialize(clock: -> { Time.current })
    @clock = clock
  end

  def login(email:, password:, pre_auth_session:)
    user = User.find_by(email: email)
    return { status: :invalid } unless user && digest_matches?(password, user.password_digest)

    session_id = rotate_session(pre_auth_session, user_id: user.id)
    { status: :authenticated, session_id: session_id, user_id: user.id }
  end

  # Marks the session inactive rather than destroying it so replay audits remain traceable.
  def logout(session_id:)
    session = UserSession.find_by(session_id: session_id)
    return { status: :logged_out } unless session

    session.update!(active: false, revoked_at: @clock.call)
    { status: :logged_out }
  end

  # Identical public status whether or not an account exists; tokens are hashed at rest.
  def request_password_reset(email:)
    user = User.find_by(email: email)
    return { status: :accepted } unless user

    raw_token = SecureRandom.urlsafe_base64(32)
    PasswordResetToken.create!(
      user_id: user.id,
      token_digest: digest_token(raw_token),
      expires_at: @clock.call + RESET_TTL_SECONDS,
      used: false
    )
    { status: :accepted, token: raw_token }
  end

  def redeem_password_reset(token:)
    digest = digest_token(token.to_s)
    now = @clock.call
    updated = PasswordResetToken
              .where(token_digest: digest, used: false)
              .where("expires_at > ?", now)
              .update_all(used: true)
    updated == 1 ? :accepted : :invalid
  end

  private

  def rotate_session(pre_auth_session, user_id:)
    ActiveRecord::Base.transaction do
      UserSession.where(session_id: pre_auth_session).delete_all
      session_id = SecureRandom.urlsafe_base64(32)
      UserSession.create!(
        session_id: session_id,
        user_id: user_id,
        active: true,
        authenticated_at: @clock.call,
        revoked_at: nil
      )
      session_id
    end
  end

  def digest_token(raw_token)
    Digest::SHA256.hexdigest(raw_token)
  end

  def digest_matches?(candidate, password_digest)
    computed = Digest::SHA256.hexdigest(candidate.to_s)
    computed.bytesize == password_digest.bytesize &&
      OpenSSL.fixed_length_secure_compare(computed, password_digest)
  end
end
