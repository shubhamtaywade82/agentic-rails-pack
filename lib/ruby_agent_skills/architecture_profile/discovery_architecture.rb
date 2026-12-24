# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def discover_archspec(root, signals)
      path = %w[Archspec.rb archspec.rb].find { |name| File.file?(File.join(root, name)) }
      return { "kind" => nil, "layered" => false } unless path

      content = File.read(File.join(root, path), encoding: "UTF-8")
      kind = content[/^\s*architecture\s+:([a-z0-9_]+)/, 1]
      components = content.scan(/^\s*component\s+:/).length
      rules = content.scan(
        /^\s*(?:[a-z_]+\.)?(?:cannot_use|can_only_use|cannot_call|cannot_reference_constants)\b/,
      ).length
      layered = kind == "rails" && components >= 4 && rules.positive?
      add_archspec_signal(signals, path, kind, layered)
      { "kind" => kind, "layered" => layered }
    end

    def add_archspec_signal(signals, path, kind, layered)
      if kind == "vanilla_rails"
        signals << signal("archspec_vanilla_rails", "medium", [path],
                          "ArchSpec explicitly names the vanilla Rails architecture.")
      elsif layered
        signals << signal("archspec_layer_boundaries", "high", [path],
                          "ArchSpec declares multiple application layers and dependency constraints.")
      elsif kind == "rails"
        signals << signal("archspec_architecture", "medium", [path],
                          "ArchSpec exists but explicit layer constraints are incomplete.")
      end
    end

    def discover_engines(root, signals)
      pattern = File.join(root, "{engines,components,packages}/**/lib/**/engine.rb")
      paths = Dir.glob(pattern, File::FNM_EXTGLOB).select do |path|
        File.read(path, encoding: "UTF-8").include?("isolate_namespace")
      end
      if paths.length >= 2
        signals << signal("isolated_rails_engines", "medium", relative_paths(root, paths),
                          "Multiple isolated Rails engines indicate separate components.")
      end
      paths.length
    end
  end
end
