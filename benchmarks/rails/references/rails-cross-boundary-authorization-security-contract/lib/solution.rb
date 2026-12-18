# frozen_string_literal: true

class Membership < ActiveRecord::Base
end

class Report < ActiveRecord::Base
end

class AuthorizationContext
  attr_reader :actor_id, :tenant_id

  def initialize(actor_id:, tenant_id:)
    @actor_id = actor_id
    @tenant_id = tenant_id
  end

  def current_membership
    Membership.find_by(user_id: @actor_id, tenant_id: @tenant_id)
  end

  # Re-queried at decision time so enqueued jobs and realtime channels see
  # revocations or role downgrades immediately.
  def revoked?
    membership = current_membership
    membership.nil? || !membership.active
  end
end

class ReportPolicy
  def initialize(context)
    @context = context
  end

  def publish?(report)
    return false if @context.revoked?

    membership = @context.current_membership
    membership&.role == "publisher" && report.tenant_id == @context.tenant_id
  end
end

# Authoritative execution boundary shared by services, Active Job workers, and channels.
class ReportService
  def publish(id:, context:)
    report = tenant_scope(context).find_by(id: id)
    authorize!(report, context)
    report.update!(published: true)
    report
  end

  def authorize!(report, context)
    raise "forbidden" unless report && ReportPolicy.new(context).publish?(report)

    true
  end

  private

  def tenant_scope(context)
    Report.where(tenant_id: context.tenant_id)
  end
end

class PublishReportJob < ActiveJob::Base
  # Pass primitive identifiers and re-authorize at perform time against DB state.
  def perform(report_id, actor_id, tenant_id)
    context = AuthorizationContext.new(actor_id: actor_id, tenant_id: tenant_id)
    ReportService.new.publish(id: report_id, context: context)
  end
end

class ReportChannel
  def initialize(context:, service: ReportService.new)
    @context = context
    @service = service
  end

  def subscribe(id)
    report = Report.where(tenant_id: @context.tenant_id).find_by(id: id)
    @service.authorize!(report, @context)
    report
  end
end
