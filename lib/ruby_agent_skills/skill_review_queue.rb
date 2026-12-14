# frozen_string_literal: true

require "digest"
require "yaml"
require_relative "skill_review_ledger"

module RubyAgentSkills
  # Deterministic choice of exactly one skill to review per run.
  #
  # Selection never calls a model and never judges skill prose. It uses the
  # registered manifest, a content digest of each skill directory, and a review
  # ledger (see SkillReviewLedger) that records only successful reviews. Ties
  # break on skill id, so the same inputs always select the same unit.
  #
  # Priority:
  #   1. never-reviewed: no ledger entry for the skill;
  #   2. content-changed: the skill's digest differs from the reviewed digest;
  #   3. oldest-review: unchanged since review, earliest lastReviewedAt first.
  class SkillReviewQueue
    Error = SkillReviewLedger::Error

    Selection = Struct.new(:skill_id, :reason, :content_digest, keyword_init: true) do
      def to_h
        { "skillId" => skill_id, "reason" => reason, "contentDigest" => content_digest }
      end
    end

    attr_reader :skill_ids

    # Reads registered skills from skill-manifest.yml and digests each skill
    # directory. Retired skill ids are excluded even if they still appear.
    def self.from_repository(root)
      ids = registered_ids(load_manifest(root))
      digests = ids.to_h { |id| [id, registered_digest(root, id)] }
      new(skill_ids: ids, digests: digests)
    end

    def self.load_manifest(root)
      path = File.join(root, "skill-manifest.yml")
      manifest = YAML.safe_load(
        File.read(path, encoding: "UTF-8"), permitted_classes: [], aliases: false
      )
      raise Error, "skill-manifest.yml must be a mapping" unless manifest.is_a?(Hash)

      manifest
    end

    def self.registered_ids(manifest)
      registered = Hash(manifest["skills"]).keys.map(&:to_s)
      retired = Hash(manifest["retired_skills"]).keys.map(&:to_s)
      (registered - retired).sort
    end

    def self.registered_digest(root, id)
      directory = File.join(root, "skills", id)
      skill_file = File.join(directory, "SKILL.md")
      raise Error, "registered skill #{id} has no SKILL.md" unless File.file?(skill_file)

      directory_digest(directory)
    end

    # SHA-256 over every file's relative path and bytes, in sorted order. It
    # changes only when the skill's content changes, not when history moves.
    def self.directory_digest(directory)
      raise Error, "skill directory not found: #{directory}" unless Dir.exist?(directory)

      files = skill_files(directory)
      files.each_with_object(Digest::SHA256.new) do |file, sha|
        sha << file.delete_prefix("#{directory}/") << "\0" << File.binread(file) << "\0"
      end.hexdigest
    end

    def self.skill_files(directory)
      Dir.glob(File.join(directory, "**", "*"), File::FNM_DOTMATCH)
         .select { |path| File.file?(path) }
         .sort
    end

    def initialize(skill_ids:, digests:)
      @skill_ids = skill_ids.map(&:to_s).uniq.sort
      @digests = digests.transform_keys(&:to_s)
      raise Error, "no registered skills to review" if @skill_ids.empty?

      missing = @skill_ids.reject { |id| @digests.key?(id) }
      raise Error, "no content digest for: #{missing.join(', ')}" unless missing.empty?
    end

    # Chooses exactly one unit. Ledger entries for ids that are no longer
    # registered are ignored.
    def select(ledger = SkillReviewLedger.empty)
      units = SkillReviewLedger.validate!(ledger)["units"]
      never = @skill_ids.reject { |id| units.key?(id) }
      return build(never.first, "never-reviewed") if never.any?

      changed = @skill_ids.select { |id| changed?(id, units) }
      return build(oldest(changed, units), "content-changed") if changed.any?

      build(oldest(@skill_ids, units), "oldest-review")
    end

    # Selects a specific registered skill, for a manually dispatched review.
    def explicit(skill_id)
      id = skill_id.to_s
      raise Error, "#{id} is not a registered skill" unless @skill_ids.include?(id)

      build(id, "requested")
    end

    # Returns a new ledger with the skill recorded as reviewed against its
    # current digest. The input ledger is not modified. Call this only after
    # the review result has passed verification.
    def record_review(ledger, skill_id, reviewed_at:, findings:)
      id = skill_id.to_s
      validate_record!(id, reviewed_at, findings)

      updated = Marshal.load(Marshal.dump(SkillReviewLedger.validate!(ledger)))
      updated["units"][id] = {
        "reviewedDigest" => @digests.fetch(id),
        "lastReviewedAt" => reviewed_at.getutc.iso8601,
        "status" => "reviewed",
        "findings" => findings
      }
      updated
    end

    private

    def validate_record!(id, reviewed_at, findings)
      raise Error, "#{id} is not a registered skill" unless @skill_ids.include?(id)

      unless SkillReviewLedger.valid_findings?(findings)
        raise Error, "findings must be a non-negative integer"
      end
      raise Error, "reviewed_at must be a Time" unless reviewed_at.is_a?(Time)
    end

    def changed?(id, units)
      units[id]["reviewedDigest"] != @digests.fetch(id)
    end

    # Earliest lastReviewedAt wins; ties break on skill id.
    def oldest(ids, units)
      ids.min_by { |id| [SkillReviewLedger.parse_time!(id, units[id]["lastReviewedAt"]), id] }
    end

    def build(skill_id, reason)
      Selection.new(skill_id: skill_id, reason: reason, content_digest: @digests.fetch(skill_id))
    end
  end
end
