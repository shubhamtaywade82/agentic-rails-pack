# frozen_string_literal: true

class Slug
  def self.call(title)
    title.downcase.gsub(/[^a-z0-9]+/, "-").gsub(/\A-+|-+\z/, "")
  end
end
