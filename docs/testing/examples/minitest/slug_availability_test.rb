# frozen_string_literal: true

require "minitest/autorun"
require "minitest/mock"
require_relative "../slug_availability"

class SlugAvailabilityTest < Minitest::Test
  def test_returns_available_when_registry_does_not_contain_slug
    registry = Minitest::Mock.new
    registry.expect(:exists?, false, ["rails-testing"])

    result = TestingHandbookExamples::SlugAvailability.call("rails-testing", registry: registry)

    assert_equal(:available, result)
    registry.verify
  end

  def test_returns_taken_when_registry_contains_slug
    registry = Minitest::Mock.new
    registry.expect(:exists?, true, ["rails-testing"])

    result = TestingHandbookExamples::SlugAvailability.call("rails-testing", registry: registry)

    assert_equal(:taken, result)
    registry.verify
  end

  def test_rejects_blank_slug_without_calling_registry
    registry = Minitest::Mock.new

    error = assert_raises(ArgumentError) do
      TestingHandbookExamples::SlugAvailability.call("  ", registry: registry)
    end

    assert_equal("slug must be present", error.message)
    registry.verify
  end
end
