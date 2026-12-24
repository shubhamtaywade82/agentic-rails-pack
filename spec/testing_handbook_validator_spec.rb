# frozen_string_literal: true

require "fileutils"
require "open3"
require "rbconfig"
require "tmpdir"

RSpec.describe "testing handbook validator" do
  let(:repository_root) { Dir.mktmpdir("testing-handbook-validator") }
  let(:validator_path) { File.expand_path("../scripts/validate_testing_handbooks.rb", __dir__) }

  before do
    docs_dir = File.join(repository_root, "docs", "testing")
    FileUtils.mkdir_p(docs_dir)

    File.write(
      File.join(docs_dir, "README.md"),
      <<~MARKDOWN
        # Testing documentation

        **Current documentation release: 1.0.0**

        RSpec and Minitest references.
      MARKDOWN
    )

    %w[RSPEC MINITEST].each do |framework|
      File.write(
        File.join(docs_dir, "#{framework}.md"),
        <<~MARKDOWN
          # #{framework} testing guide

          > **Version:** 1.0.0

          ## 1. Purpose and boundaries

          Framework-specific testing guidance.
        MARKDOWN
      )
    end

    File.write(
      File.join(repository_root, "Gemfile.lock"),
      <<~LOCK
        GEM
          specs:
            rspec-core (3.13.7)
      LOCK
    )
  end

  after do
    FileUtils.remove_entry(repository_root) if File.directory?(repository_root)
  end

  it "runs successfully in a fresh Ruby process without ambient Set loading" do
    stdout, stderr, status = Open3.capture3(
      RbConfig.ruby,
      validator_path,
      "--root",
      repository_root
    )

    expect(status).to be_success, "stdout:\n#{stdout}\nstderr:\n#{stderr}"
    expect(stdout).to include("Testing handbook validation passed.")
  end
  it "rejects duplicate headings that create ambiguous generated anchors" do
    handbook_path = File.join(repository_root, "docs", "testing", "RSPEC.md")
    File.write(
      handbook_path,
      File.read(handbook_path) + "\n## Repeated topic\n\n## Repeated topic\n"
    )

    _stdout, stderr, status = Open3.capture3(
      RbConfig.ruby, validator_path, "--root", repository_root
    )

    expect(status).not_to be_success
    expect(stderr).to include("duplicate heading anchor")
    expect(stderr).to include("repeated-topic")
  end

  it "rejects broken relative Markdown links in the handbooks and README" do
    readme_path = File.join(repository_root, "docs", "testing", "README.md")
    File.write(readme_path, File.read(readme_path) + "\n[Missing](DOES_NOT_EXIST.md)\n")

    _stdout, stderr, status = Open3.capture3(
      RbConfig.ruby, validator_path, "--root", repository_root
    )

    expect(status).not_to be_success
    expect(stderr).to include("broken local Markdown link")
    expect(stderr).to include("DOES_NOT_EXIST.md")
  end

end
