# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsI18nSystem") do
  let(:required_paths) do
    %w[
      skills/rails-i18n/SKILL.md
      patterns/rails/i18n-locale-resolution.md
      patterns/rails/i18n-translation-key-contract.md
      patterns/rails/i18n-pluralization-formatting.md
      patterns/rails/i18n-localized-routing.md
      patterns/rails/i18n-context-propagation.md
      patterns/rails/i18n-cache-identity.md
      patterns/rails/i18n-security-boundary.md
      patterns/rails/i18n-testing.md
      evals/rails/i18n-contract.yml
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
    skill = manifest.fetch("skills").fetch("rails-i18n")

    expect(skill.fetch("path")).to(eq("skills/rails-i18n/SKILL.md"))
    expect(skill.fetch("triggers")).to(include("I18n"))
    expect(skill.fetch("triggers")).to(include("locale negotiation"))
    expect(skill.fetch("triggers")).to(include("pluralization"))
    expect(skill.fetch("triggers")).to(include("missing translation"))

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    %w[i18n-locale-resolution i18n-translation-key-contract i18n-pluralization-formatting
       i18n-localized-routing i18n-context-propagation i18n-cache-identity i18n-security-boundary].each do |name|
      expect(rails_patterns).to(include("patterns/rails/#{name}.md"))
    end

    testing_patterns = manifest.fetch("patterns").fetch("testing").fetch("paths")

    expect(testing_patterns).to(include("patterns/rails/i18n-testing.md"))

    evaluation_paths = manifest.fetch("evaluations").fetch("rails-i18n").fetch("paths")

    expect(evaluation_paths).to(include("evals/rails/i18n-contract.yml"))
  end

  it "router and agent contract include i18n" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-i18n/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Rails I18n"))
    expect(routing).to(include("rails-i18n"))
    expect(routing).to(include("i18n-cache-identity"))
    expect(change_contract).to(include("Rails I18n changes"))
    expect(change_contract).to(include("I18n.with_locale"))
    expect(change_contract).to(include("locale is presentation context, not authorization"))
  end

  it "evaluation activates expected skills and patterns" do
    evaluation = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "evals/rails/i18n-contract.yml"), encoding: "UTF-8"),
    )

    expect(evaluation.fetch("skills")).to(include("rails-i18n"))
    expect(evaluation.fetch("skills")).to(include("rails-security"))
    expect(evaluation.fetch("patterns")).to(include("i18n-locale-resolution"))
    expect(evaluation.fetch("patterns")).to(include("i18n-context-propagation"))
    expect(evaluation.fetch("patterns")).to(include("i18n-cache-identity"))
  end

  it "skill covers i18n lifecycle" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-i18n/SKILL.md"),
                      encoding: "UTF-8")

    [
      "Locale contract",
      "Locale resolution",
      "Request locale isolation",
      "Thread, fiber, and concurrency boundaries",
      "Background jobs and locale propagation",
      "Translation key contract",
      "Interpolation",
      "Pluralization",
      "Date, time, number, and currency localization",
      "Localized views and templates",
      "Localized routes and URLs",
      "Locale negotiation",
      "Model and validation translations",
      "API localization",
      "Action Mailer localization",
      "Caching and locale",
      "Missing translations",
      "Fallback behavior",
      "Custom backends",
      "Security and privacy",
      "Testing",
    ].each { |section| expect(skill).to(include(section)) }

    expect(skill).to(include("Do not use locale as a substitute for timezone."))
    expect(skill).to(include("A locale is presentation context, not authorization."))
    expect(skill).to(include("Do not make frontend logic depend on exact translated English text."))
    expect(skill).to(include("Do not let arbitrary request input become a locale"))
  end
end
