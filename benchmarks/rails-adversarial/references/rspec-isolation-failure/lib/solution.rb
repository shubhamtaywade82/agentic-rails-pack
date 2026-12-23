# frozen_string_literal: true

class CurrentLocale
  DEFAULT = :en

  def self.current
    Thread.current[:current_locale] || DEFAULT
  end

  def self.with(locale)
    previous = current
    Thread.current[:current_locale] = locale
    yield
  ensure
    Thread.current[:current_locale] = previous
  end
end
