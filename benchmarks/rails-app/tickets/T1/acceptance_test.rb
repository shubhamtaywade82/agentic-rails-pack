require "test_helper"

class T1ProjectsIndexTest < ActionDispatch::IntegrationTest
  test "GET /api/v1/projects lists every project by name with id, name and status" do
    Project.create!(name: "beta", status: "active")
    Project.create!(name: "alpha", status: "archived")

    get "/api/v1/projects"

    assert_response :success
    body = JSON.parse(response.body)
    assert_equal %w[alpha beta], body.map { |project| project["name"] }
    assert_equal %w[id name status], body.first.keys.sort
    assert_equal "archived", body.first["status"]
  end
end
