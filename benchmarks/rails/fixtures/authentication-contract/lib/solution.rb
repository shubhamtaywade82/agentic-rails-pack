# frozen_string_literal: true

require "digest"
require "securerandom"

class User < ActiveRecord::Base
end

class UserSession < ActiveRecord::Base
end

class PasswordResetToken < ActiveRecord::Base
end

class AuthenticationService
  def initialize(clock: -> { Time.current })
    @clock = clock
  end

  def login(email:, password:, pre_auth_session:)
    user = User.find_by(email: email)
    return { status: :invalid } unless user && Digest::SHA256.hexdigest(password) == user.password_digest

    # Broken: reuses pre-auth session identifier (session fixation)
    UserSession.create!(session_id: pre_auth_session, user_id: user.id, authenticated_at: @clock.call)
    { status: :authenticated, session_id: pre_auth_session, user_id: user.id }
  end

  def logout(session_id:)
    UserSession.where(session_id: session_id).delete_all
    { status: :logged_out }
  end

  def request_password_reset(email:)
    user = User.find_by(email: email)
    raw_token = SecureRandom.hex(16)
    if user
      PasswordResetToken.create!(
        user_id: user.id,
        token_digest: Digest::SHA256.hexdigest(raw_token),
        expires_at: @clock.call + 900,
        used: false
      )
    end
    { status: :accepted, raw_token: raw_token }
  end

  def redeem_password_reset(token:)
    record = PasswordResetToken.find_by(token_digest: Digest::SHA256.hexdigest(token.to_s))
    return :invalid unless record && record.expires_at > @clock.call && !record.used

    record.update!(used: true)
    :accepted
  end
end
