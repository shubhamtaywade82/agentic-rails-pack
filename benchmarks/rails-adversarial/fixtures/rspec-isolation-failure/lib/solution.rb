# frozen_string_literal: true

class CurrentLocale
  def self.current
    raise NotImplementedError
  end

  def self.with(_locale)
    raise NotImplementedError
  end
end
