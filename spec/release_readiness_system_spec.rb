# frozen_string_literal: true

require "open3"
require "rbconfig"

RSpec.describe "ReleaseReadinessSystem" do
  ROOT_d0f226 = File.expand_path("..", __dir__)

  it "release readiness audit passes" do
    stdout, stderr, status = Open3.capture3(
      RbConfig.ruby,
      File.join(ROOT_d0f226, "scripts", "audit_release_readiness.rb"),
      chdir: ROOT_d0f226
    )

    expect(status).to be_success, "#{stdout}\n#{stderr}"
    expect(stdout).to include("Release readiness audit passed.")
  end

  it "public release files exist" do
    %w[CONTRIBUTING.md SECURITY.md CHANGELOG.md].each do |path|
      expect(File.file?(File.join(ROOT_d0f226, path))).to be true
    end
  end
end
