# frozen_string_literal: true

require "digest"
require "json"

root = File.expand_path("..", __dir__)
manifest = JSON.parse(File.read(File.join(root, "source-manifest.json"), encoding: "UTF-8"))
abort "Unexpected handbook version" unless manifest.fetch("handbook_version") == "2.77.0"
abort "Unexpected source-fence inventory" unless manifest.fetch("source_fences").map { |item| item.fetch("ordinal") } == [6, 7, 8, 9, 10, 12, 77, 83, 89, 93, 150, 156, 157, 172]

manifest.fetch("source_fences").each do |item|
  path = File.join(root, item.fetch("path"))
  abort "Missing source fence: #{item.fetch('path')}" unless File.file?(path)

  actual = Digest::SHA256.file(path).hexdigest
  expected = item.fetch("sha256")
  abort "Source fence #{item.fetch('ordinal')} checksum mismatch: #{actual}" unless actual == expected
end

puts "RSpec handbook source provenance verified: #{manifest.fetch('source_fences').length} fences from v#{manifest.fetch('handbook_version')}"
