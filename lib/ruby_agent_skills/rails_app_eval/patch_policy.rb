# frozen_string_literal: true

module RubyAgentSkills
  class RailsAppEval
    # Refuses a candidate patch before any test runs. Pure string analysis: no git, no filesystem.
    #
    # File headers are read only before a file's first hunk. Inside a hunk, a line starting with
    # "+++ " is added content, not a header. Honouring it would let a candidate overwrite the path
    # it is judged by and apply an edit to a reserved file the policy never saw.
    class PatchPolicy
      UNSUPPORTED = /^(GIT binary patch|Binary files |rename from |copy from )/
      # Diff headers spell the null side this way on every platform; compare the literal as written.
      DEV_NULL = "/dev/null" # rubocop:disable Style/FileNull
      Change = Struct.new(:path, :new_file, :in_hunk, keyword_init: true)

      def initialize(ticket)
        @ticket = ticket
      end

      # Returns the reasons a patch is refused. An empty list means the policy allows it.
      def reasons(patch_text)
        return ["patch is empty"] if patch_text.strip.empty?

        unsupported = patch_text.match?(UNSUPPORTED) ? [unsupported_reason] : []
        unsupported + parse_changes(patch_text).flat_map { |change| path_reasons(change) }
      end

      private

      attr_reader :ticket

      def unsupported_reason
        "patch contains a binary, rename or copy, which is not accepted"
      end

      def parse_changes(patch_text)
        patch_text.each_line.with_object([]) do |line, changes|
          if line.start_with?("diff --git ")
            changes << Change.new(path: nil, new_file: false, in_hunk: false)
          elsif changes.any?
            apply_line(changes.last, line)
          end
        end
      end

      def apply_line(change, line)
        if line.start_with?("@@")
          change.in_hunk = true
        elsif !change.in_hunk
          apply_header(change, line)
        end
      end

      def apply_header(change, line)
        if line.start_with?("new file mode ")
          change.new_file = true
        elsif line.start_with?("+++ ")
          target = line.delete_prefix("+++ ").strip
          change.path = target.sub(%r{\A[ab]/}, "") unless target == DEV_NULL
        end
      end

      def path_reasons(change)
        path = change.path
        return ["patch touches no path (missing +++ header)"] if path.nil?
        return ["patch path #{path.inspect} is not relative to the fixture"] if escapes?(path)

        reserved_reasons(path) + (change.new_file ? forbidden_reasons(path) : [])
      end

      def escapes?(path)
        path.start_with?("/") || path.split("/").include?("..")
      end

      def reserved_reasons(path)
        ticket.reserved_paths.filter_map do |reserved|
          "patch changes #{path}, which is reserved (#{reserved})" if path.start_with?(reserved)
        end
      end

      def forbidden_reasons(path)
        ticket.forbidden_new_paths.filter_map do |forbidden|
          "patch adds #{path}, which the ticket forbids under #{forbidden}" \
            if path.start_with?(forbidden)
        end
      end
    end
  end
end
