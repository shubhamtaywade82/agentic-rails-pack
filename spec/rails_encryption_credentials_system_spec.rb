# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsEncryptionCredentialsSystem") do
  let(:required_paths) do
    %w[
      skills/rails-encryption-credentials-engineering/SKILL.md
      patterns/rails/credentials-store-contract.md
      patterns/rails/credentials-environment-selection.md
      patterns/rails/master-key-boundary.md
      patterns/rails/credentials-editing-workflow.md
      patterns/rails/secret-key-base-contract.md
      patterns/rails/credentials-redaction-contract.md
      patterns/rails/active-record-encryption-contract.md
      patterns/rails/deterministic-encryption-query-contract.md
      patterns/rails/encrypted-storage-capacity-contract.md
      patterns/rails/encrypted-data-migration-contract.md
      patterns/rails/encryption-key-rotation-contract.md
      patterns/rails/credentials-testing-contract.md
      evals/rails/encryption-credentials-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each { |p| expect(File.file?(File.join(ROOT_DIR, p))).to(be(true)) }
  end

  it "manifest registration" do
    m = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    s = m.fetch("skills").fetch("rails-encryption-credentials-engineering")

    expect(s.fetch("path")).to(eq("skills/rails-encryption-credentials-engineering/SKILL.md"))
    %w[credentials config/credentials.yml.enc config/credentials master.key RAILS_MASTER_KEY
       credentials:edit credentials:show secret_key_base Active Record Encryption
       ActiveRecord::Encryption encrypts deterministic encryption encrypted attribute
       key rotation db:encryption:init].each do |t|
      expect(s.fetch("triggers")).to(include(t))
    end
    rails = m.fetch("patterns").fetch("rails").fetch("paths")

    required_paths.grep(%r{^patterns/rails/}).each { |p| expect(rails).to(include(p)) }
    expect(m.fetch("patterns").fetch("testing").fetch("paths"))
      .to(include("patterns/rails/credentials-testing-contract.md"))
    eval_paths = m.fetch("evaluations")
                  .fetch("rails-encryption-credentials-engineering").fetch("paths")
    expect(eval_paths).to(include("evals/rails/encryption-credentials-contract.yml"))
  end

  it "router agents validator" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(
      File.join(ROOT_DIR,
                "skills/rails-encryption-credentials-engineering/SKILL.md"), encoding: "UTF-8"
    )
    validator = File.read(File.join(ROOT_DIR, "bin/validate"), encoding: "UTF-8")

    expect(routing).to(include("Rails Encryption and Credentials engineering"))
    expect(routing).to(include("rails-encryption-credentials-engineering"))
    expect(change_contract).to(include("Rails encryption/credentials changes"))
    expect(change_contract).to(include("RAILS_MASTER_KEY"))
    expect(validator).to(include("rails_encryption_credentials_system_test.rb"))
  end

  it "evaluation contract" do
    e = YAML.safe_load(File.read(
                         File.join(ROOT_DIR,
                                   "evals/rails/encryption-credentials-contract.yml"),
                         encoding: "UTF-8",
                       ))

    expect(e.fetch("skills")).to(include("rails-encryption-credentials-engineering"))
    expect(e.fetch("patterns")).to(include("active-record-encryption-contract"))
    expect(e.fetch("patterns")).to(include("encryption-key-rotation-contract"))
    expect(e.fetch("checks").last).to(eq("scope_control"))
  end

  it "skill contract" do
    s = File.read(File.join(ROOT_DIR, "skills/rails-encryption-credentials-engineering/SKILL.md"),
                  encoding: "UTF-8")

    [
      "Credential stores and environment selection", "Master-key boundary", "Secret lifecycle",
      "Application-level encryption", "Key management", "Storage and query implications",
      "Migration and rotation", "Secret-safe observability", "Testing strategy"
    ].each { |x| expect(s).to(include(x)) }
    expect(s).to(include("Do not claim a secret is secure merely because it is encrypted at rest."))
  end
end
