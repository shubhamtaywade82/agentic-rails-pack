# frozen_string_literal: true

module TestingHandbookExamples
  # Public collaborator contract used by the service below. Applications
  # provide an adapter backed by their own persistence layer.
  class SlugRegistry
    def exists?(_slug)
      raise NotImplementedError, "Implement #exists? in an application adapter"
    end
  end

  class SlugAvailability
    def self.call(slug, registry:)
      normalized_slug = slug.to_s.strip
      raise ArgumentError, "slug must be present" if normalized_slug.empty?

      registry.exists?(normalized_slug) ? :taken : :available
    end
  end
end
