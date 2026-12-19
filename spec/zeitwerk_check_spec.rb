# frozen_string_literal: true

require "json"
require "open3"
require "tmpdir"

RSpec.describe("ZeitwerkCheckCli") do
  it "reports generic mode without rails" do
    Dir.mktmpdir do |root|
      stdout, status = Open3.capture2("ruby", File.join(ROOT_DIR, "bin/zeitwerk-check"), root)

      expect(status).to(be_success)
      result = JSON.parse(stdout)

      expect(result.fetch("mode")).to(eq("generic"))
      expect(result.fetch("checks").fetch("rails_zeitwerk_check").fetch("status")).to(eq("skipped"))
    end
  end
end
