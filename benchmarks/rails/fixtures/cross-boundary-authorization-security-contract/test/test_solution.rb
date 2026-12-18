# frozen_string_literal: true

require_relative "test_helper"
require_relative "../lib/solution"

class CrossBoundaryAuthorizationContractTest < Minitest::Test
  def setup
    @membership = Membership.create!(user_id: 7, tenant_id: 10, role: "publisher", active: true)
    @tenant_a_report = Report.create!(tenant_id: 10, owner_id: 7, published: false)
    @tenant_b_report = Report.create!(tenant_id: 11, owner_id: 7, published: false)
    @service = ReportService.new
  end

  def test_direct_service_invocation_enforces_tenant_and_role
    context = AuthorizationContext.new(actor_id: 7, tenant_id: 10)

    assert @service.publish(id: @tenant_a_report.id, context: context).published
    assert_raises(RuntimeError) { @service.publish(id: @tenant_b_report.id, context: context) }
  end

  def test_active_job_reauthorizes_after_database_membership_revocation
    perform_enqueued_jobs do
      PublishReportJob.perform_later(@tenant_a_report.id, 7, 10)
    end
    assert @tenant_a_report.reload.published

    second = Report.create!(tenant_id: 10, owner_id: 7, published: false)
    PublishReportJob.perform_later(second.id, 7, 10)
    @membership.update!(active: false)

    assert_raises(RuntimeError) { perform_enqueued_jobs }
    refute second.reload.published
  end

  def test_channel_rechecks_live_membership_state
    context = AuthorizationContext.new(actor_id: 7, tenant_id: 10)
    channel = ReportChannel.new(context: context)

    assert channel.subscribe(@tenant_a_report.id)

    @membership.update!(active: false)

    assert_raises(RuntimeError) { channel.subscribe(@tenant_a_report.id) }
  end

  def test_cross_tenant_and_viewer_roles_are_rejected
    Membership.create!(user_id: 8, tenant_id: 10, role: "viewer", active: true)
    viewer_context = AuthorizationContext.new(actor_id: 8, tenant_id: 10)

    assert_raises(RuntimeError) { @service.publish(id: @tenant_a_report.id, context: viewer_context) }
    refute @tenant_b_report.reload.published
  end
end
