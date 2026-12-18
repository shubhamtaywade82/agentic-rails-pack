# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "minitest/autorun"
require "active_job/test_helper"

class Minitest::Test
  include ActiveJob::TestHelper

  def before_setup
    super
    ActionMailer::Base.deliveries.clear
    clear_enqueued_jobs
  end
end
