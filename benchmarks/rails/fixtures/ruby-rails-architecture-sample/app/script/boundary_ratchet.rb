#!/usr/bin/env ruby
# Fails when any package records more boundary violations than the committed baseline.
# `packwerk check` rejects a new violation; this also rejects quietly recording it with update-todo.
#
#   ruby script/boundary_ratchet.rb           # CI: compare
#   ruby script/boundary_ratchet.rb --update  # after fixing some: lower the baseline
require "yaml"

class BoundaryRatchet
  BASELINE = "config/boundary_baseline.yml"

  def initialize(root)
    @root = root
  end

  # package => number of (constant, violation type, file) entries in its package_todo.yml
  def current
    Dir.glob("**/package_todo.yml", base: @root).sort.to_h do |path|
      [ File.dirname(path), count(YAML.safe_load_file(File.join(@root, path)) || {}) ]
    end
  end

  def baseline
    path = File.join(@root, BASELINE)
    File.exist?(path) ? YAML.safe_load_file(path) || {} : nil
  end

  def increases(from = baseline || {})
    current.filter_map do |package, now|
      before = from.fetch(package, 0)
      "#{package}: #{before} -> #{now}" if now > before
    end
  end

  # Writes the first baseline, and afterwards only ever lowers it.
  def update!
    existing = baseline
    worse = existing ? increases(existing) : []
    return worse if worse.any?

    File.write(File.join(@root, BASELINE), current.to_yaml)
    []
  end

  private

  def count(todo)
    todo.values.flat_map(&:values).sum { |entry| entry["violations"].size * entry["files"].size }
  end
end

if $PROGRAM_NAME == __FILE__
  ratchet = BoundaryRatchet.new(Dir.pwd)
  update = ARGV.include?("--update")
  abort "No #{BoundaryRatchet::BASELINE}. Run with --update and commit it." unless update || ratchet.baseline

  worse = update ? ratchet.update! : ratchet.increases
  abort "Boundary violations went up:\n  #{worse.join("\n  ")}" if worse.any?

  puts "Boundary violations: #{ratchet.current.values.sum} (none added)"
end
