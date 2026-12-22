# frozen_string_literal: true

class FactGate
  FACT_CLASSES = %i[observed derived inferred unknown].freeze

  def self.evaluate(manifest:, required_facts: [])
    facts = manifest.is_a?(Hash) ? manifest[:facts] : nil
    return blocked("manifest") unless facts.is_a?(Array)

    blocking = []
    unverified = []
    seen = {}
    facts.each { |fact| assess(fact, blocking, unverified, seen) }
    Array(required_facts).map(&:to_s).each do |required|
      blocking << required unless seen[required]
    end

    blocking = blocking.uniq.sort
    unverified = unverified.uniq.sort
    {
      status: blocking.empty? ? :proceed : :blocked,
      blocking_ids: blocking,
      unverified_ids: unverified
    }
  end

  def self.assess(fact, blocking, unverified, seen)
    id = fact.is_a?(Hash) ? fact[:id].to_s : ""
    fact_class = fact.is_a?(Hash) ? fact[:class].to_s.to_sym : nil
    critical = fact.is_a?(Hash) ? fact[:task_critical] : nil
    unless !id.empty? && FACT_CLASSES.include?(fact_class) && [true, false].include?(critical)
      return blocking << (id.empty? ? "manifest" : id)
    end

    seen[id] = true
    return blocking << id unless provenance?(fact, fact_class)

    if critical && %i[inferred unknown].include?(fact_class)
      blocking << id
    elsif %i[inferred unknown].include?(fact_class)
      unverified << id
    end
  end

  def self.provenance?(fact, fact_class)
    case fact_class
    when :observed, :derived then !fact[:source].to_s.strip.empty?
    when :inferred then !fact[:basis].to_s.strip.empty?
    when :unknown then true
    end
  end

  def self.blocked(id)
    { status: :blocked, blocking_ids: [id], unverified_ids: [] }
  end
end
