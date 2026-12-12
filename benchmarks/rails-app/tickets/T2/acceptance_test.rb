require "test_helper"

class T2ValidationsTest < ActiveSupport::TestCase
  test "a project needs a name" do
    refute Project.new(name: "").valid?
    refute Project.new(name: nil).valid?
  end

  test "project names are unique regardless of case" do
    Project.create!(name: "Alpha")
    project = Project.new(name: "alpha")

    refute project.valid?
    assert project.errors[:name].any?
  end

  test "a task needs a title" do
    project = Project.create!(name: "Gamma")

    refute Task.new(project: project, title: " ").valid?
    assert Task.new(project: project, title: "write spec").valid?
  end
end
