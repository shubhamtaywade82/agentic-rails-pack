# frozen_string_literal: true

require_relative "test_helper"
require_relative "../lib/solution"

class SignupFormTest < Minitest::Test
  def test_rails_application_boots
    assert_predicate Rails.application, :initialized?
    assert_includes SignupForm.ancestors, ActiveModel::Model
  end

  def test_validation_errors
    form = SignupForm.new(name: "", email: "bad", password: "short")

    refute form.valid?
    assert form.errors.of_kind?(:name, :blank)
    assert form.errors.of_kind?(:email, :invalid)
    assert form.errors.of_kind?(:password, :too_short)
  end

  def test_conversion_and_privacy
    form = SignupForm.new(name: "A", email: "a@test", password: "secretsecret")

    assert_same form, form.to_model
    assert_equal "SignupForm", form.model_name.name
    refute form.as_json.key?("password")
    refute form.as_json.key?(:password)
  end
end
