# frozen_string_literal: true

require_relative "framework"

class ProfileService
  def initialize(cluster:)
    @cluster = cluster
    @dirty = Hash.new { |hash, key| hash[key] = {} }
  end

  def update(session_id:, user_id:, name:)
    shard = @cluster.shard_for(user_id)
    record = @cluster.write_primary(shard: shard, user_id: user_id, name: name)
    @dirty[session_id][[shard, user_id]] = true
    record
  end

  def fetch(session_id:, user_id:)
    shard = @cluster.shard_for(user_id)
    key = [shard, user_id]
    if read_from_primary?(session_id, key)
      @cluster.read_primary(shard: shard, user_id: user_id)
    else
      @dirty[session_id].delete(key)
      @cluster.read_replica(shard: shard, user_id: user_id)
    end
  end

  private

  def read_from_primary?(session_id, key)
    shard, user_id = key
    @dirty[session_id].key?(key) && !@cluster.replica_current?(shard: shard, user_id: user_id)
  end
end
