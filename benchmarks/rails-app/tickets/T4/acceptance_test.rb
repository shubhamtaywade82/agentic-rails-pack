require "test_helper"
require "csv"

class T4TasksCsvTest < ActionDispatch::IntegrationTest
  test "GET /api/v1/projects/:id/tasks.csv returns only that project's tasks as CSV" do
    project = Project.create!(name: "Zeta")
    project.tasks.create!(title: "first", done: false)
    project.tasks.create!(title: "second", done: true)
    Project.create!(name: "Other").tasks.create!(title: "elsewhere")

    get "/api/v1/projects/#{project.id}/tasks.csv"

    assert_response :success
    assert_equal "text/csv", response.media_type
    rows = CSV.parse(response.body)
    assert_equal %w[id title done], rows.first
    assert_equal [["first", "false"], ["second", "true"]], rows.drop(1).map { |row| row.drop(1) }
  end
end
