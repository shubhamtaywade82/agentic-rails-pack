# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def load_catalogs(root)
      paths = {
        "profiles" => PROFILE_CATALOG,
        "standards" => STANDARDS_CATALOG,
        "decisions" => DECISIONS_CATALOG,
        "enforcement" => ENFORCEMENT_CATALOG,
      }
      catalogs = {}
      errors = []

      paths.each do |name, relative|
        path = safe_path(root, relative)
        unless path && File.file?(path)
          errors << "missing catalog: #{relative}"
          next
        end
        catalogs[name] = load_yaml(path)
      rescue Psych::Exception => e
        errors << "#{relative}: invalid YAML: #{e.message.lines.first&.strip}"
      end
      [catalogs, errors]
    end

    def load_yaml(path)
      YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [], aliases: false)
    end

    def safe_path(root, relative)
      return nil unless relative.is_a?(String) && !relative.empty?
      return nil if Pathname.new(relative).absolute?

      expanded_root = File.realpath(root)
      expanded_path = File.expand_path(relative, expanded_root)
      return unless expanded_path.start_with?("#{expanded_root}#{File::SEPARATOR}")
      return expanded_path unless File.exist?(expanded_path)

      resolved_path = File.realpath(expanded_path)
      resolved_path.start_with?("#{expanded_root}#{File::SEPARATOR}") ? resolved_path : nil
    end
  end
end
