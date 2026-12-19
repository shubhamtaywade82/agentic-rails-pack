# frozen_string_literal: true

require "open3"
require "rbconfig"

RSpec.describe "CiToolchainSystem" do
  ROOT_eb214d = File.expand_path("..", __dir__)

  it "ci toolchain audit passes" do
    stdout, stderr, status = Open3.capture3(
      RbConfig.ruby,
      File.join(ROOT_eb214d, "scripts", "audit_ci_toolchain.rb"),
      chdir: ROOT_eb214d
    )

    expect(status).to be_success, "#{stdout}\n#{stderr}"
    expect(stdout).to include("CI toolchain audit passed.")
  end

  it "validate workflow uses node24 compatible checkout" do
    workflow = File.read(File.join(ROOT_eb214d, ".github", "workflows", "validate.yml"),
                         encoding: "UTF-8")
    reusable = File.read(File.join(ROOT_eb214d, ".github", "workflows", "reusable-ruby-ci.yml"),
                         encoding: "UTF-8")
    combined = workflow + reusable

    expect(combined).to match(%r{actions/checkout@(?:v7|[0-9a-f]{40}\s+#\s*v7)})
    expect(combined).not_to include("actions/checkout@v4")
  end
end
