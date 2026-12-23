# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class ReplicaShardConsistencyWithheldTest < Minitest::Test
  def setup
    @cluster = Cluster.new(shards: 2)
    @service = ProfileService.new(cluster: @cluster)
  end

  def test_read_your_writes_until_replica_catches_up
    @service.update(session_id: "s1", user_id: 1, name: "Grace")

    assert_equal({ id: 1, name: "Grace" }, @service.fetch(session_id: "s1", user_id: 1))
    assert_equal :primary, @cluster.last_read_role

    @cluster.replicate!
    assert_equal({ id: 1, name: "Grace" }, @service.fetch(session_id: "s1", user_id: 1))
    assert_equal :replica, @cluster.last_read_role
  end

  def test_shards_are_selected_from_the_account_key
    @service.update(session_id: "s1", user_id: 3, name: "Lin")

    assert @cluster.stored_on_primary?(shard: 1, user_id: 3)
    refute @cluster.stored_on_primary?(shard: 0, user_id: 3)
  end
end
