#!/usr/bin/env ruby
# frozen_string_literal: true

require "yaml"

ROOT = File.expand_path("..", __dir__)
MANIFEST_PATH = File.join(ROOT, "skill-manifest.yml")
ROUTING_PATH = File.join(ROOT, "router", "ROUTING.md")
CASES_PATH = File.join(ROOT, "router", "ROUTING_CASES.yml")

abort "missing skill-manifest.yml" unless File.file?(MANIFEST_PATH)
abort "missing router/ROUTING.md" unless File.file?(ROUTING_PATH)
abort "missing router/ROUTING_CASES.yml" unless File.file?(CASES_PATH)

manifest = YAML.safe_load(
  File.read(MANIFEST_PATH, encoding: "UTF-8"),
  permitted_classes: [],
  aliases: false
)
routing = File.read(ROUTING_PATH, encoding: "UTF-8")
cases = YAML.safe_load(
  File.read(CASES_PATH, encoding: "UTF-8"),
  permitted_classes: [],
  aliases: false
)

skills = manifest.fetch("skills").keys.to_set
entries = Array(cases.fetch("cases"))
errors = []

errors << "routing cases must not be empty" if entries.empty?
ids = Set.new

entries.each_with_index do |entry, index|
  prefix = "case #{index}"

  unless entry.is_a?(Hash)
    errors << "#{prefix}: must be a mapping"
    next
  end

  id = entry["id"].to_s
  errors << "#{prefix}: id must be kebab-case" unless id.match?(/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/)
  errors << "#{prefix}: duplicate id #{id}" unless ids.add?(id)
  errors << "#{id}: prompt must not be empty" if entry["prompt"].to_s.strip.empty?

  primary = Array(entry["primary_skills"]).map(&:to_s)
  secondary = Array(entry["secondary_skills"]).map(&:to_s)

  errors << "#{id}: primary_skills must not be empty" if primary.empty?
  overlap = primary & secondary
  errors << "#{id}: primary/secondary skill overlap: #{overlap.join(', ')}" unless overlap.empty?

  (primary + secondary).uniq.each do |skill|
    errors << "#{id}: unknown skill #{skill}" unless skills.include?(skill)
  end

  errors << "#{id}: boundary must not be empty" if entry["boundary"].to_s.strip.empty?
end

required_boundaries = %w[
  authentication-vs-authorization
  authorization-vs-persistence
  authorization-vs-background-execution
  realtime-vs-authorization
  api-vs-security
  api-vs-controller
  validation-vs-database
  performance-vs-persistence
  loading-vs-runtime
  routing-vs-controller
  initialization-vs-runtime
  caching-vs-authorization
  engine-vs-host-routing
  encryption-vs-operations
]
covered_boundaries = entries.to_set { |entry| entry["boundary"].to_s }
missing_boundaries = required_boundaries.reject { |boundary| covered_boundaries.include?(boundary) }
unless missing_boundaries.empty?
  errors << "routing boundary coverage missing: #{missing_boundaries.join(', ')}"
end

routing_contract = manifest.fetch("routing", {})
unless routing_contract["contract"].to_s == "router/ROUTING.md"
  errors << "manifest routing contract path missing"
end
unless routing_contract["cases"].to_s == "router/ROUTING_CASES.yml"
  errors << "manifest routing cases path missing"
end
unless routing_contract["audit"].to_s == "scripts/audit_skill_routing.rb"
  errors << "manifest routing audit path missing"
end
unless routing_contract["result_schema"].to_s == "docs/ROUTING_EVAL_RESULT_SCHEMA.md"
  errors << "manifest routing result schema path missing"
end
unless routing_contract["evaluation_runner"].to_s == "bin/routing-eval"
  errors << "manifest routing evaluation runner path missing"
end
unless routing_contract["campaign_manifest"].to_s == "router/ROUTING_CAMPAIGN.yml"
  errors << "manifest routing campaign manifest path missing"
end
{
  "ollama_adapter" => "bin/routing-agent-ollama",
  "cursor_adapter" => "bin/routing-agent-cursor",
  "antigravity_adapter" => "bin/routing-agent-antigravity",
  "opencode_adapter" => "bin/routing-agent-opencode"
}.each do |key, path|
  errors << "manifest #{key} path missing" unless routing_contract[key].to_s == path
  errors << "routing adapter missing: #{path}" unless File.file?(File.join(ROOT, path))
end
unless routing_contract["campaign_runner"].to_s == "bin/routing-campaign"
  errors << "manifest campaign runner path missing"
end
unless routing_contract["campaign_analyzer"].to_s == "bin/routing-analyze"
  errors << "manifest campaign analyzer path missing"
end

campaign_runner_path = File.join(ROOT, routing_contract.fetch("campaign_runner", ""))
campaign_analyzer_path = File.join(ROOT, routing_contract.fetch("campaign_analyzer", ""))
errors << "routing campaign runner missing" unless File.file?(campaign_runner_path)
errors << "routing campaign analyzer missing" unless File.file?(campaign_analyzer_path)
unless routing_contract["remediation_policy"].to_s == "router/ROUTING_REMEDIATION.yml"
  errors << "manifest remediation policy path missing"
end
unless routing_contract["remediation_comparator"].to_s == "bin/routing-compare"
  errors << "manifest remediation comparator path missing"
end

remediation_policy_path = File.join(ROOT, routing_contract.fetch("remediation_policy", ""))
remediation_comparator_path = File.join(ROOT, routing_contract.fetch("remediation_comparator", ""))
errors << "routing remediation policy missing" unless File.file?(remediation_policy_path)
errors << "routing remediation comparator missing" unless File.file?(remediation_comparator_path)
unless routing_contract["experiment_runner"].to_s == "bin/routing-experiment"
  errors << "manifest experiment runner path missing"
end
experiment_runner_path = File.join(ROOT, routing_contract.fetch("experiment_runner", ""))
errors << "routing experiment runner missing" unless File.file?(experiment_runner_path)
unless routing_contract["evidence_packager"].to_s == "bin/routing-evidence"
  errors << "manifest evidence packager path missing"
end
evidence_packager_path = File.join(ROOT, routing_contract.fetch("evidence_packager", ""))
errors << "routing evidence packager missing" unless File.file?(evidence_packager_path)
unless routing_contract["evidence_verifier"].to_s == "bin/routing-evidence-verify"
  errors << "manifest evidence verifier path missing"
end
evidence_verifier_path = File.join(ROOT, routing_contract.fetch("evidence_verifier", ""))
errors << "routing evidence verifier missing" unless File.file?(evidence_verifier_path)
unless routing_contract["evidence_archiver"].to_s == "bin/routing-archive"
  errors << "manifest evidence archiver path missing"
end
evidence_archiver_path = File.join(ROOT, routing_contract.fetch("evidence_archiver", ""))
errors << "routing evidence archiver missing" unless File.file?(evidence_archiver_path)
unless routing_contract["evidence_archive_schema"].to_s == "docs/ROUTING_EVIDENCE_ARCHIVE_SCHEMA.md"
  errors << "manifest evidence archive schema path missing"
end
evidence_archive_schema_path = File.join(ROOT,
                                         routing_contract.fetch("evidence_archive_schema", ""))
errors << "routing evidence archive schema missing" unless File.file?(evidence_archive_schema_path)
unless routing_contract["campaign_verifier"].to_s == "bin/routing-campaign-verify"
  errors << "manifest campaign verifier path missing"
end
campaign_verifier_path = File.join(ROOT, routing_contract.fetch("campaign_verifier", ""))
errors << "routing campaign verifier missing" unless File.file?(campaign_verifier_path)
unless routing_contract["campaign_intake_schema"].to_s == "docs/ROUTING_CAMPAIGN_INTAKE_SCHEMA.md"
  errors << "manifest campaign intake schema path missing"
end
campaign_intake_schema_path = File.join(ROOT, routing_contract.fetch("campaign_intake_schema", ""))
errors << "routing campaign intake schema missing" unless File.file?(campaign_intake_schema_path)
unless routing_contract["campaign_evidence_packager"].to_s == "bin/routing-campaign-evidence"
  errors << "manifest campaign evidence packager path missing"
end
campaign_evidence_packager_path = File.join(ROOT,
                                            routing_contract.fetch("campaign_evidence_packager",
                                                                   ""))
unless File.file?(campaign_evidence_packager_path)
  errors << "routing campaign evidence packager missing"
end
unless routing_contract["campaign_evidence_schema"].to_s == "docs/ROUTING_CAMPAIGN_EVIDENCE_SCHEMA.md"
  errors << "manifest campaign evidence schema path missing"
end
campaign_evidence_schema_path = File.join(ROOT,
                                          routing_contract.fetch("campaign_evidence_schema", ""))
unless File.file?(campaign_evidence_schema_path)
  errors << "routing campaign evidence schema missing"
end
unless routing_contract["campaign_evidence_verifier"].to_s == "bin/routing-campaign-evidence-verify"
  errors << "manifest campaign evidence verifier path missing"
end
campaign_evidence_verifier_path = File.join(ROOT,
                                            routing_contract.fetch("campaign_evidence_verifier",
                                                                   ""))
unless File.file?(campaign_evidence_verifier_path)
  errors << "routing campaign evidence verifier missing"
end
unless routing_contract["campaign_evidence_verification_schema"].to_s == "docs/ROUTING_CAMPAIGN_EVIDENCE_VERIFICATION_SCHEMA.md"
  errors << "manifest campaign evidence verification schema path missing"
end
campaign_evidence_verification_schema_path = File.join(ROOT,
                                                       routing_contract.fetch(
                                                         "campaign_evidence_verification_schema", ""
                                                       ))
unless File.file?(campaign_evidence_verification_schema_path)
  errors << "routing campaign evidence verification schema missing"
end
unless routing_contract["campaign_preflight"].to_s == "bin/routing-campaign-preflight"
  errors << "manifest campaign preflight path missing"
end
campaign_preflight_path = File.join(ROOT, routing_contract.fetch("campaign_preflight", ""))
errors << "routing campaign preflight missing" unless File.file?(campaign_preflight_path)
unless routing_contract["campaign_preflight_schema"].to_s == "docs/ROUTING_CAMPAIGN_PREFLIGHT_SCHEMA.md"
  errors << "manifest campaign preflight schema path missing"
end
campaign_preflight_schema_path = File.join(ROOT,
                                           routing_contract.fetch("campaign_preflight_schema", ""))
unless File.file?(campaign_preflight_schema_path)
  errors << "routing campaign preflight schema missing"
end
unless routing_contract["external_handoff"].to_s == "bin/routing-campaign-handoff"
  errors << "manifest external handoff path missing"
end
external_handoff_path = File.join(ROOT, routing_contract.fetch("external_handoff", ""))
errors << "routing external handoff missing" unless File.file?(external_handoff_path)
unless routing_contract["external_handoff_schema"].to_s == "docs/ROUTING_EXTERNAL_CAMPAIGN_SCHEMA.md"
  errors << "manifest external handoff schema path missing"
end
unless routing_contract["external_handoff_verifier"].to_s == "bin/routing-campaign-handoff-verify"
  errors << "manifest external handoff verifier path missing"
end
external_handoff_verifier_path = File.join(ROOT,
                                           routing_contract.fetch("external_handoff_verifier", ""))
errors << "external handoff verifier missing" unless File.file?(external_handoff_verifier_path)
external_handoff_schema_path = File.join(ROOT,
                                         routing_contract.fetch("external_handoff_schema", ""))
errors << "routing external handoff schema missing" unless File.file?(external_handoff_schema_path)
unless routing_contract["hidden_benchmark_contract"].to_s == "router/ROUTING_HIDDEN_BENCHMARK.yml"
  errors << "manifest hidden benchmark contract path missing"
end
hidden_benchmark_path = File.join(ROOT, routing_contract.fetch("hidden_benchmark_contract", ""))
errors << "hidden benchmark contract missing" unless File.file?(hidden_benchmark_path)
hidden_benchmark = YAML.safe_load(File.read(hidden_benchmark_path, encoding: "UTF-8"),
                                  permitted_classes: [], aliases: false)
unless hidden_benchmark["source"] == "external-only"
  errors << "hidden benchmark must be external-only"
end
unless hidden_benchmark.fetch("cases", {})["gold_labels"] == "external-only"
  errors << "hidden benchmark gold labels must remain external-only"
end
unless hidden_benchmark.fetch("cases", {})["repository_storage"] == "forbidden"
  errors << "hidden benchmark repository storage must be forbidden"
end
unless routing_contract["model_matrix_contract"].to_s == "router/ROUTING_MODEL_MATRIX.yml"
  errors << "manifest model matrix path missing"
end
model_matrix_path = File.join(ROOT, routing_contract.fetch("model_matrix_contract", ""))
errors << "routing model matrix contract missing" unless File.file?(model_matrix_path)
unless routing_contract["model_matrix_schema"].to_s == "docs/ROUTING_MODEL_MATRIX_SCHEMA.md"
  errors << "manifest model matrix schema path missing"
end
model_matrix_schema_path = File.join(ROOT, routing_contract.fetch("model_matrix_schema", ""))
errors << "routing model matrix schema missing" unless File.file?(model_matrix_schema_path)
model_matrix = YAML.safe_load(File.read(model_matrix_path, encoding: "UTF-8"),
                              permitted_classes: [], aliases: false)
unless model_matrix["source"] == "explicit-runtime-configuration"
  errors << "model matrix must use explicit runtime configuration"
end
unless model_matrix.fetch("controls", {})["descriptive_comparison_only"] == true
  errors << "model matrix comparison must be descriptive-only"
end
unless model_matrix.fetch("controls", {})["do_not_compare_unexecuted_models"] == true
  errors << "model matrix must reject unexecuted comparisons"
end
unless model_matrix.fetch("controls", {})["no_synthetic_results"] == true
  errors << "model matrix must prohibit synthetic results"
end
unless routing_contract["model_matrix_campaign_runner"].to_s == "bin/routing-model-matrix-campaign"
  errors << "manifest model matrix campaign runner path missing"
end
model_matrix_campaign_runner_path = File.join(ROOT,
                                              routing_contract.fetch(
                                                "model_matrix_campaign_runner", ""
                                              ))
unless File.file?(model_matrix_campaign_runner_path)
  errors << "model matrix campaign runner missing"
end
unless model_matrix.fetch("execution", {})["provider"] == "ollama"
  errors << "model matrix must use provider ollama"
end
unless routing_contract["hidden_benchmark_intake"].to_s == "bin/routing-hidden-benchmark-intake"
  errors << "manifest hidden benchmark intake path missing"
end
hidden_intake_path = File.join(ROOT, routing_contract.fetch("hidden_benchmark_intake", ""))
errors << "hidden benchmark intake missing" unless File.file?(hidden_intake_path)
unless routing_contract["hidden_benchmark_intake_schema"].to_s == "docs/ROUTING_HIDDEN_BENCHMARK_INTAKE.md"
  errors << "manifest hidden benchmark intake schema path missing"
end
hidden_intake_schema_path = File.join(ROOT,
                                      routing_contract.fetch("hidden_benchmark_intake_schema", ""))
errors << "hidden benchmark intake schema missing" unless File.file?(hidden_intake_schema_path)
unless hidden_benchmark.fetch("ingestion", {})["evidence_copy_into_repository"] == "forbidden"
  errors << "hidden benchmark must forbid repository evidence copies"
end
unless routing_contract["campaign_preflight_verifier"].to_s == "bin/routing-campaign-preflight-verify"
  errors << "manifest campaign preflight verifier path missing"
end
unless routing_contract["campaign_provenance_verifier"].to_s == "bin/routing-campaign-provenance-verify"
  errors << "manifest campaign provenance verifier path missing"
end
campaign_provenance_verifier_path = File.join(ROOT,
                                              routing_contract.fetch(
                                                "campaign_provenance_verifier", ""
                                              ))
unless File.file?(campaign_provenance_verifier_path)
  errors << "campaign provenance verifier missing"
end
unless routing_contract["campaign_provenance_schema"].to_s == "docs/ROUTING_CAMPAIGN_PROVENANCE_BINDING.md"
  errors << "manifest campaign provenance schema path missing"
end
campaign_provenance_schema_path = File.join(ROOT,
                                            routing_contract.fetch("campaign_provenance_schema",
                                                                   ""))
errors << "campaign provenance schema missing" unless File.file?(campaign_provenance_schema_path)
campaign_preflight_verifier_path = File.join(ROOT,
                                             routing_contract.fetch("campaign_preflight_verifier",
                                                                    ""))
unless File.file?(campaign_preflight_verifier_path)
  errors << "routing campaign preflight verifier missing"
end
unless routing_contract["campaign_intake_v2"].to_s == "bin/routing-campaign-import"
  errors << "manifest campaign intake v2 path missing"
end
campaign_intake_v2_path = File.join(ROOT, routing_contract.fetch("campaign_intake_v2", ""))
errors << "routing campaign intake v2 missing" unless File.file?(campaign_intake_v2_path)
unless routing_contract["campaign_intake_v2_schema"].to_s == "docs/ROUTING_CAMPAIGN_INTAKE_V2.md"
  errors << "manifest campaign intake v2 schema path missing"
end
campaign_intake_v2_schema_path = File.join(ROOT,
                                           routing_contract.fetch("campaign_intake_v2_schema", ""))
unless File.file?(campaign_intake_v2_schema_path)
  errors << "routing campaign intake v2 schema missing"
end
unless routing_contract["evidence_schema"].to_s == "docs/ROUTING_EVIDENCE_SCHEMA.md"
  errors << "manifest evidence schema path missing"
end
evidence_schema_path = File.join(ROOT, routing_contract.fetch("evidence_schema", ""))
errors << "routing evidence schema missing" unless File.file?(evidence_schema_path)

campaign_path = File.join(ROOT, routing_contract.fetch("campaign_manifest", ""))
if File.file?(campaign_path)
  campaign = YAML.safe_load(File.read(campaign_path, encoding: "UTF-8"), permitted_classes: [],
                                                                         aliases: false)
  errors << "routing campaign id missing" if campaign["id"].to_s.empty?
  repetitions = campaign.fetch("execution", {}).fetch("repetitions", 0).to_i
  errors << "routing campaign repetitions must be >= 1" unless repetitions >= 1
  campaign_case_file = File.join(ROOT, campaign.fetch("cases_file", ""))
  errors << "routing campaign cases_file missing" unless campaign_case_file == CASES_PATH
else
  errors << "routing campaign manifest missing #{routing_contract['campaign_manifest']}"
end

required_router_sections = [
  "Routing quality contract",
  "Primary skill",
  "Secondary skill",
  "routing case",
  "authentication and authorization",
  "cross-boundary"
]
required_router_sections.each do |term|
  unless routing.downcase.include?(term.downcase)
    errors << "router/ROUTING.md missing routing-quality term #{term.inspect}"
  end
end

if errors.any?
  errors.each { |error| warn "ERROR: #{error}" }
  abort "#{errors.length} routing audit error(s)"
end

puts "Skill routing quality audit"
puts "  cases: #{entries.length}"
puts "  covered boundaries: #{covered_boundaries.length}"
puts "  registered skills available: #{skills.length}"
puts "Skill routing quality audit passed."
