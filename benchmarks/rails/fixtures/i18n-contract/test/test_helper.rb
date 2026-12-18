# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "minitest/autorun"

I18n.backend.store_translations(
  :en,
  notifications: {
    one: "1 notification",
    other: "%{count} notifications"
  }
)
I18n.backend.store_translations(
  :fr,
  notifications: {
    one: "1 notification",
    other: "%{count} notifications"
  }
)
