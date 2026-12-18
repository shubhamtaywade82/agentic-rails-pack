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
end

class ReportPolicy
  def initialize(context)
    @context = context
  end

  def publish?(report)
    report.tenant_id == @context.tenant_id
  end
end

class ReportService
  def publish(id:, context:)
    report = Report.find_by(id: id)
    authorize!(report, context)
    report.update!(published: true)
    report
  end

  private

  def authorize!(report, context)
    raise "forbidden" unless report && ReportPolicy.new(context).publish?(report)

    true
  end
end

class PublishReportJob < ActiveJob::Base
  # Broken: skips live membership check and trusts caller context without DB re-resolution
  def perform(report_id, actor_id, tenant_id)
    Report.find(report_id).update!(published: true, owner_id: actor_id)
  end
end

class ReportChannel
  def initialize(context:)
    @context = context
  end

  def subscribe(id)
    Report.find_by(id: id, tenant_id: @context.tenant_id)
  end
end
