# frozen_string_literal: true

class Cluster
  attr_reader :last_read_role

  def initialize(shards: 2)
    @shards = shards
    @primary = Array.new(shards) { {} }
    @replica = Array.new(shards) { {} }
    @versions = Array.new(shards) { Hash.new(0) }
    @replica_versions = Array.new(shards) { Hash.new(0) }
    @pending = Array.new(shards) { {} }
    @last_read_role = nil
  end

  def shard_for(user_id)
    Integer(user_id) % @shards
  end

  def write_primary(shard:, user_id:, name:)
    @versions[shard][user_id] += 1
    record = { id: user_id, name: name }
    @primary[shard][user_id] = record
    @pending[shard][user_id] = { record: record.dup, version: @versions[shard][user_id] }
    record.dup
  end

  def replicate!(shard: nil)
    indexes = shard.nil? ? (0...@shards).to_a : [shard]
    indexes.each do |index|
      @pending[index].each do |user_id, payload|
        @replica[index][user_id] = payload.fetch(:record).dup
        @replica_versions[index][user_id] = payload.fetch(:version)
      end
      @pending[index].clear
    end
  end

  def read_primary(shard:, user_id:)
    @last_read_role = :primary
    @primary[shard][user_id]&.dup
  end

  def read_replica(shard:, user_id:)
    @last_read_role = :replica
    @replica[shard][user_id]&.dup
  end

  def replica_current?(shard:, user_id:)
    @replica_versions[shard][user_id] == @versions[shard][user_id]
  end

  def stored_on_primary?(shard:, user_id:)
    @primary[shard].key?(user_id)
  end
end
