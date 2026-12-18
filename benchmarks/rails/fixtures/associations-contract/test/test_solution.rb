# frozen_string_literal: true

require_relative "test_helper"
require_relative "../lib/solution"

class AssociationsContractTest < Minitest::Test
  def setup
    @account = Account.create!(tenant_id: 10, name: "Core")
    @project = Project.create!(tenant_id: 10, name: "Billing")
  end

  def test_through_membership_links_account_and_project_in_active_record
    membership = Membership.create!(account: @account, project: @project, state: "active")

    assert_equal @account.id, membership.account.id
    assert_equal [@project.id], @account.projects.pluck(:id)
  end

  def test_polymorphic_types_are_allowlisted_without_constantize
    target = AttachmentTarget.new(type: "Project")
    attachment = Attachment.create!(attachable_type: target.type, attachable_id: @project.id, filename: "spec.pdf")

    assert_equal @project, attachment.attachable
    assert_raises(ArgumentError) { AttachmentTarget.new(type: "User") }
  end

  def test_recent_loading_prevents_n_plus_one_and_autosave_links_transactional_record
    second = Project.create!(tenant_id: 10, name: "Ledger")
    Membership.create!(account: @account, project: @project, state: "active")
    Membership.create!(account: @account, project: second, state: "active")

    queries = capture_selects { @names = AssociationContract.new(account: @account).recent_project_names }

    assert_equal %w[Billing Ledger].sort, @names.sort
    assert_operator queries.length, :<=, 2, "expected eager-loaded queries, got #{queries.length}"

    third = Project.create!(tenant_id: 10, name: "Treasury")
    AssociationContract.new(account: @account).autosave!(third)

    assert_includes @account.projects.reload.pluck(:id), third.id
  end

  private

  def capture_selects
    statements = []
    subscriber = ->(*, payload) { statements << payload[:sql] if payload[:sql]&.start_with?("SELECT") }
    ActiveSupport::Notifications.subscribed(subscriber, "sql.active_record") { yield }
    statements
  end
end
