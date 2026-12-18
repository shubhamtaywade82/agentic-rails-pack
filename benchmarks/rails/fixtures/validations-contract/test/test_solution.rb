# frozen_string_literal: true

require_relative "test_helper"
require_relative "../lib/solution"

class ValidationsContractTest < Minitest::Test
  def test_default_context_does_not_apply_publish_only_rules
    project = Project.new(name: "Roadmap", tenant_id: 10)

    assert_predicate project, :valid?
    refute project.valid?(:publish)
    assert_equal :blank, project.errors.where(:description).first.type
  end

  def test_conditional_invitation_validation_is_deterministic
    assert_predicate Invitation.new(delivery: "sms"), :valid?
    invalid = Invitation.new(delivery: "email")

    refute_predicate invalid, :valid?
    assert_equal :blank, invalid.errors.where(:address).first.type
  end

  def test_tenant_scoped_uniqueness_is_enforced_in_model_and_database
    TenantToken.create!(tenant_id: 10, token: "abc")

    assert_predicate TenantToken.new(tenant_id: 11, token: "abc"), :valid?
    duplicate = TenantToken.new(tenant_id: 10, token: "abc")

    refute_predicate duplicate, :valid?
    assert_equal :taken, duplicate.errors.where(:token).first.type
    assert_raises(ActiveRecord::RecordNotUnique) do
      TenantToken.insert_all!([{ tenant_id: 10, token: "abc" }])
    end
  end

  def test_errors_have_stable_identity
    project = Project.new(name: "", tenant_id: 10)

    refute_predicate project, :valid?
    assert_equal :blank, project.errors.where(:name).first.type
  end

  def test_reusable_rule_is_shared_across_models
    assert_predicate Organization.new(name: "Acme", slug: "acme", tenant_id: 10), :valid?

    organization = Organization.new(name: "Acme", slug: "A!", tenant_id: 10)

    refute_predicate organization, :valid?
    assert_equal :invalid, organization.errors.where(:slug).first.type
  end

  def test_user_validation_requires_owned_organization
    org = Organization.create!(name: "Acme", slug: "acme", tenant_id: 10)

    assert_predicate User.new(email: "a@example.test", organization: org), :valid?

    orphan = User.new(email: "", organization: nil)

    refute_predicate orphan, :valid?
    assert_equal :blank, orphan.errors.where(:email).first.type
    assert_equal :blank, orphan.errors.where(:organization).first.type
  end
end
