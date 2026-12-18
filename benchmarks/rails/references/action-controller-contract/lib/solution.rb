# frozen_string_literal: true

class Report < ActiveRecord::Base
end

class ReportsController < ActionController::Base
  rescue_from ActionController::ParameterMissing, with: :render_bad_request

  def index
    report_params = params.expect(report: [:id])
    report = Report.find_by(id: report_params[:id])
    return render_bad_request unless report
    return head :forbidden unless authorize(report)

    etag_key = [report.id, report.version, request.format.symbol]
    return unless stale?(etag: etag_key, template: false)

    respond_to do |format|
      format.json { render json: { id: report.id, name: report.name } }
      format.html { render html: ERB::Util.html_escape(report.name).html_safe }
      format.any { head :not_acceptable }
    end
  end

  def download
    report = Report.find_by(id: params[:id])
    return render_bad_request unless report
    return head :forbidden unless authorize(report)

    response.headers["Content-Type"] = "text/csv"
    response.headers["Content-Disposition"] = %(attachment; filename="report-#{report.id}.csv")
    self.response_body = Enumerator.new do |yielder|
      report.csv_data.each_line { |line| yielder << line }
    end
  end

  private

  def current_user_id
    request.headers["X-User-Id"].to_i
  end

  def authorize(report)
    report.user_id == current_user_id
  end

  def render_bad_request
    render plain: "invalid report input", status: :bad_request
  end
end
