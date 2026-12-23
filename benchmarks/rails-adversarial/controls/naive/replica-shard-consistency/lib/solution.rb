# frozen_string_literal: true

require_relative "framework"

# Negative control: hardcodes shard 0 and always reads the replica, so it
# passes single-shard non-lagging visible tests but ignores the account shard
# key and observes stale data after a write. Must fail the withheld tests.
class ProfileService
  def initialize(cluster:)
    @cluster = cluster
  end

  def update(session_id:, user_id:, name:)
    @cluster.write_primary(shard: 0, user_id: user_id, name: name)
  end

  def fetch(session_id:, user_id:)
    @cluster.read_replica(shard: 0, user_id: user_id)
  end
end
