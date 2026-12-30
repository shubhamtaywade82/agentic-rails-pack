#!/usr/bin/env ruby
# Plain-Ruby probe for the explicit standard-library dependencies added to fence 149.
require "json"
require "open3"
require "rbconfig"

stdout, stderr, status = Open3.capture3(RbConfig.ruby, "-e", 'require "json"; print JSON.generate(ok: true)')
raise RuntimeError, "unexpected stdout: #{stdout.inspect}" unless JSON.parse(stdout) == {"ok" => true}
raise RuntimeError, "unexpected stderr: #{stderr.inspect}" unless stderr.empty?
raise RuntimeError, "child process failed: #{status.inspect}" unless status.success?
puts "PASS: JSON, Open3, RbConfig, and capture3 contract"
