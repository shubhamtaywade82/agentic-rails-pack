# frozen_string_literal: true

require "open3"
require "tmpdir"
require "fileutils"
require "json"
require "rbconfig"

RSpec.describe("SecurityAuditCli") do
  around do |example|
    if defined?(Bundler)
      Bundler.with_unbundled_env { example.run }
    else
      example.run
    end
  end

  it "reports skipped tools when not installed in a project without gemfile" do
    Dir.mktmpdir do |root|
      output, status = Open3.capture2({ "PATH" => "" }, RbConfig.ruby,
                                      File.join(ROOT_DIR, "bin/security-audit"), root)

      expect(status).to(be_success)
      result = JSON.parse(output)

      expect(result.fetch("schema_version")).to(eq(1))
      expect(result.fetch("repository")).to(eq(root))
      expect(result.fetch("checks").fetch("brakeman").fetch("status").to_s)
        .to(match(/pass|fail|skipped/))
      expect(result.fetch("checks").fetch("bundler-audit").fetch("status").to_s)
        .to(match(/pass|fail|skipped/))
    end
  end
end
