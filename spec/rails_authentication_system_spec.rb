# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsAuthenticationSystem") do
  describe "RailsAuthenticationSystemTest" do
    let(:required_paths) do
      %w[
        skills/rails-authentication/SKILL.md
        patterns/rails/authentication-mechanism-boundary.md
        patterns/rails/credential-storage-contract.md
        patterns/rails/session-lifecycle-contract.md
        patterns/rails/session-fixation-rotation.md
        patterns/rails/session-revocation-contract.md
        patterns/rails/password-recovery-contract.md
        patterns/rails/login-abuse-controls.md
        patterns/rails/remember-me-contract.md
        patterns/rails/browser-api-auth-boundary.md
        patterns/rails/authentication-context-propagation.md
        patterns/rails/authentication-freshness-boundary.md
        patterns/testing/authentication-testing.md
        evals/rails/authentication-contract.yml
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
      skill = manifest.fetch("skills").fetch("rails-authentication")

      expect(skill.fetch("path")).to(eq("skills/rails-authentication/SKILL.md"))
      [
        "authentication",
        "session",
        "sign in",
        "sign out",
        "password reset",
        "session fixation",
        "session revocation",
        "remember me",
        "bearer token",
        "account lockout",
      ].each { |trigger| expect(skill.fetch("triggers")).to(include(trigger)) }

      rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

      %w[
        authentication-mechanism-boundary
        credential-storage-contract
        session-lifecycle-contract
        session-fixation-rotation
        session-revocation-contract
        password-recovery-contract
        login-abuse-controls
        remember-me-contract
        browser-api-auth-boundary
        authentication-context-propagation
        authentication-freshness-boundary
      ].each do |name|
        expect(rails_patterns).to(include("patterns/rails/#{name}.md"))
      end

      testing_patterns = manifest.fetch("patterns").fetch("testing").fetch("paths")

      expect(testing_patterns).to(include("patterns/testing/authentication-testing.md"))

      evaluation_paths = manifest.fetch("evaluations").fetch("rails-authentication").fetch("paths")

      expect(evaluation_paths).to(include("evals/rails/authentication-contract.yml"))
    end

    it "router and agent contract include authentication" do
      routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
      change_contract = File.read(File.join(ROOT_DIR, "skills/rails-authentication/SKILL.md"),
                                  encoding: "UTF-8")

      expect(routing).to(include("Rails Authentication engineering"))
      expect(routing).to(include("rails-authentication"))
      expect(routing).to(include("session-fixation-rotation"))

      expect(change_contract).to(include("Rails authentication changes"))
      expect(change_contract).to(include("authentication and authorization remain separate"))
      expect(change_contract).to(include("session fixation"))
      expect(change_contract).to(include("credential material"))
    end

    it "evaluation activates expected skills and patterns" do
      evaluation = YAML.safe_load(
        File.read(File.join(ROOT_DIR, "evals/rails/authentication-contract.yml"),
                  encoding: "UTF-8"),
      )

      expect(evaluation.fetch("skills")).to(include("rails-authentication"))
      expect(evaluation.fetch("skills")).to(include("rails-security"))
      expect(evaluation.fetch("skills")).to(include("rails-test-engineering"))
      expect(evaluation.fetch("patterns")).to(include("session-fixation-rotation"))
      expect(evaluation.fetch("patterns")).to(include("password-recovery-contract"))
      expect(evaluation.fetch("patterns")).to(include("browser-api-auth-boundary"))
      expect(evaluation.fetch("patterns")).to(include("authentication-testing"))
    end

    it "skill covers authentication lifecycle" do
      skill = File.read(File.join(ROOT_DIR, "skills/rails-authentication/SKILL.md"),
                        encoding: "UTF-8")

      [
        "Authentication mechanism boundary",
        "Credential storage",
        "Authentication state machine",
        "Session lifecycle",
        "Session fixation and rotation",
        "Session revocation",
        "Password reset and recovery",
        "Login abuse controls",
        "Remember-me and persistent login",
        "Browser authentication versus API authentication",
        "Authentication context propagation",
        "Failure contracts",
        "Security-sensitive operations",
        "Observability and audit",
        "Testing strategy",
        "Multi-device session management",
        "Compromise response",
      ].each { |section| expect(skill).to(include(section)) }

      expect(skill).to(include("Authentication answers:"))
      expect(skill).to(include("Authorization answers a different question"))
      expect(skill).to(include(
                         "A successful login must not preserve attacker-controlled pre-authentication session state.",
                       ))
      expect(skill).to(include("Reset tokens must not be logged"))
      expect(skill).to(include("Never serialize passwords, session cookies, bearer tokens"))
    end
  end

  describe "RailsAuthenticationRails8ContractTest" do
    it "rails8 built-in authentication defaults and fallbacks" do
      skill = File.read(File.join(ROOT_DIR, "skills/rails-authentication/SKILL.md"),
                        encoding: "UTF-8")

      missing = ["rails generate authentication", "Current.session", "generates_token_for",
                 "rate_limit", "Devise", "Rails 7.1"].reject { |tok| skill.include?(tok) }

      expect(missing).to(be_empty, "missing tokens: #{missing.join(', ')}")
    end
  end
end
