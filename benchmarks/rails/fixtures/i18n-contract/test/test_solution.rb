# frozen_string_literal: true

require_relative "test_helper"
require_relative "../lib/solution"

class I18nContractTest < Minitest::Test
  def setup
    @resolver = LocaleResolver.new
    @translator = NotificationTranslator.new
  end

  def test_rails_application_boots_with_i18n
    assert_predicate Rails.application, :initialized?
    assert_equal %i[en fr], I18n.available_locales
  end

  def test_supported_and_unsupported_locales
    assert_equal :fr, @resolver.resolve(:fr)
    assert_equal :en, @resolver.resolve(:xx)
  end

  def test_locale_is_scoped_without_global_mutation
    before = I18n.locale
    value = @resolver.with_locale(:fr) { I18n.locale }

    assert_equal :fr, value
    assert_equal before, I18n.locale
  end

  def test_pluralization_and_cache_identity
    assert_equal "2 notifications", @translator.pluralize(2, locale: :en)
    assert_equal "1 notification", @translator.pluralize(1, locale: :fr)
    refute_equal @translator.cache_key(1, locale: :en), @translator.cache_key(1, locale: :fr)
  end

  def test_job_locale_is_explicit
    assert_equal({ locale: :fr }, @translator.propagate_to_job(locale: :fr))
  end
end
