require "test_helper"

class T3ArchiveTest < ActiveSupport::TestCase
  test "archive! sets the status to archived, persists it and returns the project" do
    project = Project.create!(name: "Delta")

    result = project.archive!

    assert_same project, result
    assert_equal "archived", project.reload.status
  end

  test "archive! is idempotent" do
    project = Project.create!(name: "Epsilon", status: "archived")

    assert_nothing_raised { project.archive! }
    assert_equal "archived", project.reload.status
  end
end
