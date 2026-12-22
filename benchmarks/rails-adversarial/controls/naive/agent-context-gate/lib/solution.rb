# frozen_string_literal: true

# Negative control: trusts every claimed fact as usable, never validates
# provenance or required-fact coverage, and reports only non-critical unknowns.
# Passes visible tests; must fail the withheld blocking tests.
class FactGate
  def self.evaluate(manifest:, required_facts: [])
    facts = Array(manifest[:facts])
    unverified = facts.select do |fact|
      %i[inferred unknown].include?(fact[:class].to_sym) && !fact[:task_critical]
    end.map { |fact| fact[:id].to_s }.sort
    { status: :proceed, blocking_ids: [], unverified_ids: unverified }
  end
end
