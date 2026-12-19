# frozen_string_literal: true

require "open3"
require "rbconfig"

RSpec.describe("ReleaseReadinessSystem") do
  it "release readiness audit passes" do
    stdout, stderr, status = Open3.capture3(
      RbConfig.ruby,
      File.join(ROOT_DIR, "scripts", "audit_release_readiness.rb"),
      chdir: ROOT_DIR,
    )

    expect(status).to(be_success, "#{stdout}\n#{stderr}")
    expect(stdout).to(include("Release readiness audit passed."))
  end

  it "public release files exist" do
    %w[CONTRIBUTING.md SECURITY.md CHANGELOG.md].each do |path|
      expect(File.file?(File.join(ROOT_DIR, path))).to(be(true))
    end
  end
end
