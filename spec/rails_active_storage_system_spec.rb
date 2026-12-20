# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsActiveStorageSystem") do
  let(:required_paths) do
    %w[
      skills/rails-active-storage/SKILL.md
      patterns/rails/active-storage-boundary.md
      patterns/rails/active-storage-upload-security.md
      patterns/rails/active-storage-direct-upload.md
      patterns/rails/active-storage-serving.md
      patterns/rails/active-storage-processing.md
      patterns/rails/active-storage-purge.md
      patterns/rails/active-storage-testing.md
      evals/rails/active-storage-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers skill patterns and evaluation" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"),
                                        encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-active-storage")

    expect(skill.fetch("path")).to(eq("skills/rails-active-storage/SKILL.md"))
    expect(skill.fetch("triggers")).to(include("Active Storage"))
    expect(skill.fetch("triggers")).to(include("direct upload"))
    expect(skill.fetch("triggers")).to(include("authenticated file access"))
    expect(skill.fetch("triggers")).to(include("storage migration"))

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    %w[active-storage-boundary active-storage-upload-security active-storage-direct-upload
       active-storage-serving active-storage-processing active-storage-purge].each do |name|
      expect(rails_patterns).to(include("patterns/rails/#{name}.md"))
    end

    testing_patterns = manifest.fetch("patterns").fetch("testing").fetch("paths")

    expect(testing_patterns).to(include("patterns/rails/active-storage-testing.md"))

    evaluation_paths = manifest.fetch("evaluations").fetch("rails-active-storage").fetch("paths")

    expect(evaluation_paths).to(include("evals/rails/active-storage-contract.yml"))
  end

  it "router and agent contract include active storage" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-active-storage/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Rails Active Storage"))
    expect(routing).to(include("rails-active-storage"))
    expect(routing).to(include("active-storage-serving"))
    expect(change_contract).to(include("Rails Active Storage changes"))
    expect(change_contract).to(include("blob identifier as an object reference, not as authorization"))
    expect(change_contract).to(include("direct uploads as a staged lifecycle"))
  end

  it "evaluation activates expected skills and patterns" do
    evaluation = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "evals/rails/active-storage-contract.yml"), encoding: "UTF-8"),
    )

    expect(evaluation.fetch("skills")).to(include("rails-active-storage"))
    expect(evaluation.fetch("skills")).to(include("rails-security"))
    expect(evaluation.fetch("patterns")).to(include("active-storage-upload-security"))
    expect(evaluation.fetch("patterns")).to(include("active-storage-serving"))
    expect(evaluation.fetch("patterns")).to(include("active-storage-purge"))
  end

  it "skill covers active storage lifecycle" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-active-storage/SKILL.md"),
                      encoding: "UTF-8")

    [
      "Attachment boundary",
      "File contract",
      "Upload authorization",
      "Tenant isolation",
      "Storage service selection",
      "Provider boundary",
      "Direct uploads",
      "File validation",
      "Serving private files",
      "Authenticated file controllers",
      "Analysis",
      "Variants and previews",
      "Replacement and deletion semantics",
      "Purge lifecycle",
      "Unattached and orphaned uploads",
      "Storage migration and mirrors",
      "Testing",
    ].each { |section| expect(skill).to(include(section)) }

    expect(skill).to(
      include("Never interpret possession of a signed blob ID as proof that the caller owns the target resource."),
    )
    expect(skill).to(include("Never switch private storage to public as a debugging shortcut."))
    expect(skill).to(include("Do not retry every storage error blindly."))
    expect(skill).to(
      include(
        "Never claim storage durability, complete replication, or successful migration " \
        "without provider/runtime evidence.",
      ),
    )
  end
end
