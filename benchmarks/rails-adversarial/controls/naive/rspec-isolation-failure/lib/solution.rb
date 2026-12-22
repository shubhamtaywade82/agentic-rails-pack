# frozen_string_literal: true

# Negative control: stores the locale in class state without ensuring
# restoration on exceptions, so one failing example leaks state into the next
# example and parallel workers overwrite each other. Passes visible tests;
# must fail the withheld isolation tests.
class CurrentLocale
  DEFAULT = :en

  def self.current
    @locale || DEFAULT
  end

  def self.with(locale)
    previous = current
    @locale = locale
    result = yield
    @locale = previous
    result
  end
end
