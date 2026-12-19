# frozen_string_literal: true

require "json"
require "open3"
require "tmpdir"
require "fileutils"

RSpec.describe "StackMinimalityToolSystem" do
  ROOT_45d12f = File.expand_path("..", __dir__)
  COMMAND = File.join(ROOT_45d12f, "bin", "stack-minimality")

  it "help lists supported commands" do
    stdout, stderr, status = Open3.capture3(COMMAND, "help", chdir: ROOT_45d12f)

    expect(status).to be_success, "#{stdout}\n#{stderr}"
    expect(stdout).to include("stack-minimality")
    expect(stdout).to include("debt")
    expect(stdout).to include("evidence")
  end

  it "debt reports markers without scanning build output" do
    Dir.mktmpdir("stack-minimality") do |dir|
      File.write(File.join(dir, "app.rb"),
                 "# stack-minimality: sequential path; revisit when volume exceeds 1m rows\n")
      FileUtils.mkdir_p(File.join(dir, "node_modules"))
      File.write(File.join(dir, "node_modules", "ignored.js"),
                 "// stack-minimality: should not be reported\n")

      stdout, stderr, status = Open3.capture3(COMMAND, "debt", dir, chdir: ROOT_45d12f)

      expect(status).to be_success, "#{stdout}\n#{stderr}"
      data = JSON.parse(stdout)

      expect(data.fetch("marker_count")).to eq(1)
      expect(data.fetch("no_trigger_count")).to eq(0)
      marker = data.fetch("markers").first

      expect(marker.fetch("file")).to eq("app.rb")
      expect(marker.fetch("line")).to eq(1)
      expect(stdout).not_to include("ignored.js")
    end
  end

  it "evidence reads a real git diff" do
    Dir.mktmpdir("stack-minimality-git") do |dir|
      system("git", "init", "-q", dir)
      File.write(File.join(dir, "README.md"), "one\n")
      system("git", "-C", dir, "add", "README.md")
      system("git", "-C", dir, "-c", "user.name=Test", "-c", "user.email=test@example.com",
             "commit", "-q", "-m", "init")
      File.write(File.join(dir, "README.md"), "one\ntwo\n")

      stdout, stderr, status = Open3.capture3(COMMAND, "evidence", dir, chdir: ROOT_45d12f)

      expect(status).to be_success, "#{stdout}\n#{stderr}"
      data = JSON.parse(stdout)

      expect(data.fetch("changed_files")).to eq(1)
      expect(data.fetch("added_lines")).to eq(1)
      expect(data.fetch("deleted_lines")).to eq(0)
      expect(data.fetch("file_delta")).to eq(1)
    end
  end
end
