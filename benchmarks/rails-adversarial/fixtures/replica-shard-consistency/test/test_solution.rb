# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class ReplicaShardConsistencyTest < Minitest::Test
  def setup
    @cluster = Cluster.new(shards: 2)
    @service = ProfileService.new(cluster: @cluster)
  end

  def test_reads_without_writes_prefer_the_replica
    @cluster.write_primary(shard: @cluster.shard_for(2), user_id: 2, name: "Ada")
    @cluster.replicate!

    assert_equal({ id: 2, name: "Ada" }, @service.fetch(session_id: "s1", user_id: 2))
    assert_equal :replica, @cluster.last_read_role
  end

  def test_replicated_write_is_visible_to_the_session
    @service.update(session_id: "s1", user_id: 2, name: "Grace")
    @cluster.replicate!

    assert_equal({ id: 2, name: "Grace" }, @service.fetch(session_id: "s1", user_id: 2))
  end
end
