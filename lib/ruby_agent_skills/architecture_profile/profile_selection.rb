# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def resolve_selection(discovery, declaration, profile_catalog)
      return declared_selection(discovery, declaration, profile_catalog) if declaration["status"] == "valid"

      inferred_selection(discovery)
    end

    def declared_selection(discovery, declaration, profile_catalog)
      base_id = declaration["base_profile"]
      detected = detected_base_candidate(discovery)
      conflicts = declared_profile_conflicts(detected, base_id, profile_catalog)
      overlays = declaration["overlays"].map do |id|
        { "id" => id, "source" => "declared", "confidence" => "high" }
      end
      warnings = discovery["warnings"].dup
      warnings << "Declared base profile conflicts with stronger repository boundary evidence." if conflicts.any?
      {
        "status" => conflicts.empty? ? "declared" : "declared_conflict",
        "base_profile" => { "id" => base_id, "source" => "declared", "confidence" => "high",
                            "rationale" => declaration["rationale"] },
        "overlays" => overlays,
        "candidate_profiles" => detected ? [detected.merge("kind" => "base")] : [],
        "signals" => discovery["signals"],
        "conflicts" => conflicts,
        "warnings" => warnings.uniq,
      }
    end

    def inferred_selection(discovery)
      return ambiguous_selection(discovery) if discovery["nested_rails_applications"].any?

      candidate = detected_base_candidate(discovery)
      base = candidate ? candidate.merge("source" => "inferred") : provisional_vanilla
      overlays, overlay_candidates = inferred_overlays(discovery)
      {
        "status" => candidate ? "inferred" : "provisional",
        "base_profile" => base,
        "overlays" => overlays,
        "candidate_profiles" => inferred_candidates(discovery, base, overlay_candidates),
        "signals" => discovery["signals"],
        "conflicts" => [],
        "warnings" => (discovery["warnings"] + base_fallback_warning(candidate)).uniq,
      }
    end

    def inferred_candidates(discovery, base, overlay_candidates)
      candidates = [base.merge("kind" => "base")]
      candidates.concat(inferred_base_candidates(discovery, base))
      candidates.concat(overlay_candidates)
      candidates
    end

    def declared_profile_conflicts(detected, base_id, profile_catalog)
      return [] unless detected && detected["id"] != base_id
      return [] unless profile_is_descendant?(detected["id"], base_id, profile_catalog)

      [{ "type" => "declared_profile_is_less_specific_than_detected_boundary",
         "declared" => base_id, "detected" => detected["id"] }]
    end

    def ambiguous_selection(discovery)
      candidate = {
        "id" => "distributed-rails-system",
        "kind" => "base",
        "confidence" => "medium",
        "reason" => "Multiple Rails application roots were found; confirm they form one distributed system.",
      }
      {
        "status" => "ambiguous",
        "base_profile" => nil,
        "overlays" => [],
        "candidate_profiles" => [candidate],
        "signals" => discovery["signals"],
        "conflicts" => [{ "type" => "multiple_rails_application_roots",
                          "paths" => discovery["nested_rails_applications"] }],
        "warnings" => ["Select an application root or declare the system profile explicitly."],
      }
    end

    def provisional_vanilla
      { "id" => "vanilla-rails-monolith", "source" => "provisional_fallback",
        "confidence" => "low",
        "rationale" => "No declared package/layer boundary was detected." }
    end

    def base_fallback_warning(candidate)
      return [] if candidate

      ["Vanilla Rails is a provisional fallback, not proof that undocumented boundaries do not exist."]
    end
  end
end
