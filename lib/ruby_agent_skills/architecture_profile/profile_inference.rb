# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def detected_base_candidate(discovery)
      if discovery["package_count"] >= 2
        return { "id" => "modular-monolith", "confidence" => "high",
                 "rationale" => "Packwerk and multiple package manifests declare domain boundaries." }
      end
      if discovery["layered_constraints"]
        return { "id" => "layered-rails-application", "confidence" => "high",
                 "rationale" => "ArchSpec declares a layered Rails architecture." }
      end
      if discovery["architecture_kind"] == "vanilla_rails"
        return {
          "id" => "vanilla-rails-monolith",
          "confidence" => "medium",
          "rationale" => "ArchSpec explicitly declares the vanilla Rails architecture.",
        }
      end

      nil
    end

    def inferred_base_candidates(discovery, selected_base)
      return [] if selected_base["id"] == "modular-monolith"
      return [] unless discovery["isolated_engine_count"] >= 2

      [{
        "id" => "modular-monolith",
        "kind" => "base_candidate",
        "confidence" => "medium",
        "reason" => "Multiple isolated engines exist; confirm bounded-context ownership and public interfaces.",
      }]
    end

    def inferred_overlays(discovery)
      if discovery["signed_webhook_handler"]
        selected = [{ "id" => "rails-api-integration-platform", "source" => "inferred",
                      "confidence" => "high", "rationale" => "A signed webhook handler was detected." }]
        return [selected, []]
      end

      candidate = if discovery["api_entrypoint"] && discovery["openapi_present"]
                    { "confidence" => "medium",
                      "reason" => "API routes and OpenAPI exist; external consumer obligations need confirmation." }
                  elsif discovery["api_entrypoint"]
                    {
                      "confidence" => "low",
                      "reason" => "API routes exist but external consumer status is not proven.",
                    }
                  end
      candidates = if candidate
                     [{ "id" => "rails-api-integration-platform", "kind" => "overlay_candidate" }.merge(candidate)]
                   else
                     []
                   end
      [[], candidates]
    end

    def profile_is_descendant?(candidate_id, ancestor_id, profile_catalog)
      profiles = profile_catalog.fetch("profiles").to_h { |profile| [profile["id"], profile] }
      current = candidate_id
      visited = []
      until current.nil? || visited.include?(current)
        return true if current == ancestor_id

        visited << current
        current = Array(profiles.dig(current, "extends")).first
      end
      false
    end
  end
end
