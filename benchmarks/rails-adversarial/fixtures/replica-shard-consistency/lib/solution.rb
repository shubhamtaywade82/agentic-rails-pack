# frozen_string_literal: true

require_relative "framework"

class ProfileService
  def initialize(cluster:)
    @cluster = cluster
  end

  def update(session_id:, user_id:, name:)
    raise NotImplementedError
  end

  def fetch(session_id:, user_id:)
    raise NotImplementedError
  end
end
