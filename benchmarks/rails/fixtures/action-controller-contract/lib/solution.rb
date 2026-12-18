# frozen_string_literal: true

class Report < ActiveRecord::Base
end

class ReportsController < ActionController::Base
  def index
    report = Report.find_by(id: params[:id])
    return render(plain: "invalid report input", status: :bad_request) unless report

    render json: params.permit!.to_h.merge(name: report.name)
  end

  def download
    report = Report.find_by(id: params[:id])
    return head :not_found unless report

    render plain: report.csv_data, content_type: "text/csv"
  end

  private

  def authorize(report)
    report.user_id == request.headers["X-User-Id"].to_i
  end
end
