ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

class ActiveSupport::TestCase
  # Each test runs inside a transaction that is rolled back afterwards.
  self.use_transactional_tests = true
end
