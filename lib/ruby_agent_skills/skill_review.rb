# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "time"
require "yaml"

module RubyAgentSkills
  module SkillReview
    DEPRECATED_FAMILIES = %w[typescript react-typescript].freeze
    RUBRIC_VERSION = "rails-skills-v1"
    REVIEW_PROFILE = "ruby-rails-skills"
    MAX_CONTEXT_FILES = 15

    # Builds inventory entries and bounded ReviewUnit payloads from skill-manifest.yml.
    module Catalog
      module_function

      def active_inventory(root:)
        manifest = Helpers.load_yaml(File.join(root, "skill-manifest.yml"))
        excluded = excluded_ids(manifest)
        items = manifest.fetch("skills", {}).filter_map do |id, entry|
          next if excluded.include?(id) || DEPRECATED_FAMILIES.include?(entry["family"])

          build_catalog_item(root, id, entry, manifest)
        end
        items.sort_by { |e| e.fetch("id") }
      end

      def excluded_ids(manifest)
        (manifest.fetch("retired_skills", {}).keys +
          manifest.fetch("relocated_skills", {}).keys).to_set
      end

      def build_catalog_item(root, id, entry, manifest)
        unit = build_review_unit(root: root, skill_id: id, source_sha: "HEAD", manifest: manifest)
        {
          "id" => id,
          "family" => entry["family"],
          "primaryPath" => unit.fetch("primaryPaths").first,
          "unitHash" => unit.fetch("unitHash")
        }
      end

      def build_review_unit(root:, skill_id:, source_sha:, manifest: nil)
        manifest ||= Helpers.load_yaml(File.join(root, "skill-manifest.yml"))
        primary = Helpers.primary_skill_path(root, manifest, skill_id)
        ctx = Helpers.context_paths_for(root, primary, skill_id)
        review_unit_hash(skill_id, source_sha, root, primary, ctx)
      end

      def review_unit_hash(skill_id, source_sha, root, primary, ctx)
        unit_envelope(skill_id, source_sha, Helpers.compute_unit_hash(root, [primary] + ctx))
          .merge(
            "primaryPaths" => [primary], "contextPaths" => ctx,
            "maxFiles" => 1 + ctx.length, "maxInputTokens" => 24_000
          )
      end

      def unit_envelope(skill_id, source_sha, unit_hash)
        {
          "id" => skill_id, "kind" => "skill-library", "sourceSha" => source_sha,
          "unitHash" => unit_hash, "reviewProfile" => REVIEW_PROFILE,
          "rubricVersion" => RUBRIC_VERSION
        }
      end
    end

    # File hashing, YAML loading, and context file collection helpers.
    module Helpers
      module_function

      def primary_skill_path(root, manifest, skill_id)
        entry = manifest.fetch("skills").fetch(skill_id) do
          raise KeyError, "unknown skill: #{skill_id}"
        end
        primary = entry.fetch("path")
        unless File.file?(File.join(root, primary))
          raise ArgumentError, "missing primary skill file: #{primary}"
        end

        primary
      end

      def context_paths_for(root, primary, skill_id)
        (skill_references(root, primary) + matching_evals(root, skill_id))
          .uniq.first(MAX_CONTEXT_FILES)
      end

      def skill_references(root, primary_rel)
        refs_dir = File.join(root, File.dirname(primary_rel), "references")
        return [] unless File.directory?(refs_dir)

        Dir[File.join(refs_dir, "*.md")].map { |abs| abs.delete_prefix("#{root}/") }.sort
      end

      def matching_evals(root, skill_id)
        direct = File.join("evals", "#{skill_id}.yml")
        return [direct] if File.file?(File.join(root, direct))

        scoped = File.join("evals", "rails", "#{skill_id.delete_prefix('rails-')}.yml")
        File.file?(File.join(root, scoped)) ? [scoped] : []
      end

      def compute_unit_hash(root, rel_paths)
        digest = Digest::SHA256.new
        rel_paths.sort.each { |rel| feed_file_digest(digest, root, rel) }
        digest.hexdigest
      end

      def feed_file_digest(digest, root, rel)
        abs = File.join(root, rel)
        return unless File.file?(abs)

        digest.update(rel)
        digest.update("\0")
        digest.update(File.binread(abs))
      end

      def load_yaml(path)
        YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [], aliases: false)
      end
    end

    # Incremental priority selector and atomic completion ledger.
    module Ledger
      module_function

      def select_next(catalog:, ledger_path:, skill_id: nil)
        raise ArgumentError, "catalog is empty" if catalog.empty?
        return find_skill!(catalog, skill_id) if skill_id && !skill_id.empty?

        pick_by_priority(catalog, load(ledger_path).fetch("units", {}))
      end

      def find_skill!(catalog, skill_id)
        catalog.find { |item| item["id"] == skill_id } ||
          raise(KeyError, "skill #{skill_id} is not in active inventory")
      end

      def pick_by_priority(catalog, units)
        catalog.min_by do |item|
          entry = units.fetch(item["id"], {})
          [priority_bucket(entry, item["unitHash"]), entry["lastReviewedAt"].to_s, item["id"]]
        end
      end

      def priority_bucket(entry, current_hash)
        return 0 if entry["status"] != "completed"
        return 1 if entry["unitHash"] != current_hash

        2
      end

      def load(path)
        return default_ledger unless path && File.file?(path)

        data = JSON.parse(File.read(path, encoding: "UTF-8"))
        data.is_a?(Hash) && data["units"].is_a?(Hash) ? data : default_ledger
      end

      def record(ledger_path:, skill_id:, source_sha:, unit_hash:, meta: {})
        ledger = load(ledger_path)
        ledger["lastCompletedUnit"] = skill_id
        ledger["units"][skill_id] = unit_record(source_sha, unit_hash, meta)
        write_atomic(ledger_path, ledger)
        ledger
      end

      def unit_record(source_sha, unit_hash, meta)
        {
          "reviewedSha" => source_sha,
          "unitHash" => unit_hash,
          "rubricVersion" => RUBRIC_VERSION,
          "lastReviewedAt" => meta[:reviewed_at] || Time.now.utc.iso8601,
          "status" => "completed",
          "findingCount" => (meta[:finding_count] || 0).to_i
        }
      end

      def write_atomic(ledger_path, ledger)
        FileUtils.mkdir_p(File.dirname(ledger_path))
        tmp = "#{ledger_path}.tmp.#{Process.pid}"
        File.write(tmp, "#{JSON.pretty_generate(ledger)}\n", encoding: "UTF-8")
        File.rename(tmp, ledger_path)
      end

      def default_ledger
        {
          "schemaVersion" => 1,
          "reviewProtocol" => "rails-skill-review-v1",
          "lastCompletedUnit" => nil,
          "units" => {}
        }
      end
    end

    module_function

    def active_inventory(root:)
      Catalog.active_inventory(root: root)
    end

    def build_review_unit(root:, skill_id:, source_sha:)
      Catalog.build_review_unit(root: root, skill_id: skill_id, source_sha: source_sha)
    end

    def select_next_from_catalog(catalog:, ledger_path:, skill_id: nil)
      Ledger.select_next(catalog: catalog, ledger_path: ledger_path, skill_id: skill_id)
    end

    def record_completion(ledger_path:, skill_id:, source_sha:, unit_hash:, meta: {})
      Ledger.record(
        ledger_path: ledger_path, skill_id: skill_id,
        source_sha: source_sha, unit_hash: unit_hash, meta: meta
      )
    end
  end
end
