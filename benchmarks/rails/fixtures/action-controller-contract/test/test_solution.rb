# frozen_string_literal: true

require_relative "test_helper"
require_relative "../lib/solution"

class ReportsControllerTest < ActionDispatch::IntegrationTest
  def app
    Rails.application
  end

  def setup
    @report = Report.create!(user_id: 7, name: "Revenue", version: 2, csv_data: "date,amount\n2026-01-01,10\n")
    @headers = { "X-User-Id" => "7" }
  end

  def test_json_and_html_enforce_params_expect_and_format_contracts
    get "/reports", params: { report: { id: @report.id, ignored: "attack" } }, headers: @headers, as: :json

    assert_response :ok
    assert_equal "application/json", response.media_type
    body = JSON.parse(response.body)

    assert_equal({ "id" => @report.id, "name" => "Revenue" }, body)
    refute body.key?("ignored")

    get "/reports", params: { report: { id: @report.id } }, headers: @headers.merge("Accept" => "text/html")

    assert_response :ok
    assert_equal "text/html", response.media_type
  end

  def test_invalid_nested_input_and_unsupported_format_return_explicit_statuses
    get "/reports", params: { report: {} }, headers: @headers.merge("Accept" => "application/json")

    assert_response :bad_request

    get "/reports", params: { report: { id: @report.id } }, headers: @headers.merge("Accept" => "application/xml")

    assert_response :not_acceptable
  end

  def test_unauthorized_user_is_rejected_with_forbidden
    get "/reports", params: { report: { id: @report.id } }, headers: { "X-User-Id" => "99" }, as: :json

    assert_response :forbidden
  end

  def test_conditional_etag_request_returns_not_modified
    get "/reports", params: { report: { id: @report.id } }, headers: @headers, as: :json
    etag = response.headers["ETag"]

    refute_nil etag
    get "/reports",
        params: { report: { id: @report.id } },
        headers: @headers.merge("If-None-Match" => etag),
        as: :json

    assert_response :not_modified
  end

  def test_download_streams_authorized_csv_as_enumerator
    get "/reports/#{@report.id}/download", headers: @headers

    assert_response :ok
    assert_equal "text/csv", response.media_type
    assert_includes response.body, "date,amount\n2026-01-01,10\n"

    get "/reports/#{@report.id}/download", headers: { "X-User-Id" => "99" }

    assert_response :forbidden
  end
end
