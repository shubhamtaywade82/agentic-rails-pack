# Records which application files write to which tables while the specs run.
#
#   bundle exec rspec -r ./script/table_writers.rb
require "set"

module TableWriters
  WRITE = /\A\s*(?:INSERT INTO|UPDATE|DELETE FROM)\s+"?(\w+)"?/i
  SEEN = Hash.new { |hash, table| hash[table] = Set.new }

  def self.record(sql)
    table = sql[WRITE, 1]
    return unless table

    # The nearest frame that belongs to this repository. A write made by a spec is left out.
    ours = %r{\A#{Regexp.escape(Dir.pwd)}/((?:app|lib|packs|engines|spec)/[^:]+)}
    file = caller_locations.lazy.filter_map { |location| location.absolute_path.to_s[ours, 1] }.first
    SEEN[table] << file if file && !file.start_with?("spec/")
  end

  def self.report
    SEEN.sort.map { |table, files| "#{table}\n#{files.sort.map { |file| "  #{file}" }.join("\n")}" }.join("\n")
  end
end

RSpec.configure do |config|
  config.before(:suite) do
    ActiveSupport::Notifications.subscribe("sql.active_record") { |event| TableWriters.record(event.payload[:sql]) }
  end

  config.after(:suite) { puts "\nTables and the files that write them\n#{TableWriters.report}" }
end
