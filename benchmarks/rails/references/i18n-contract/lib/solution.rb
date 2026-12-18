# frozen_string_literal: true

class LocaleResolver
  SUPPORTED = %i[en fr].freeze

  def initialize(default: :en)
    @default = default
  end

  def resolve(value)
    candidate = value.to_sym
    I18n.available_locales.include?(candidate) ? candidate : @default
  end

  def with_locale(value, &block)
    I18n.with_locale(resolve(value), &block)
  end
end

class NotificationTranslator
  def pluralize(count, locale:)
    I18n.t("notifications", count: count, locale: locale)
  end

  def cache_key(resource_id, locale:)
    "notification:#{resource_id}:#{locale}"
  end

  def propagate_to_job(locale:)
    { locale: locale }
  end
end
