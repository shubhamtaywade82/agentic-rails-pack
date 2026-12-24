# frozen_string_literal: true

module TestingHandbookExamples
  class SlugNormalizer
    def self.call(value)
      value.to_s
           .strip
           .downcase
           .gsub(/[^a-z0-9]+/, "-")
           .gsub(/\A-+|-+\z/, "")
    end
  end
end
