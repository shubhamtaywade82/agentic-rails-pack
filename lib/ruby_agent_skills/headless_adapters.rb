# frozen_string_literal: true

require "json"
require "open3"
require "yaml"

module RubyAgentSkills
  module HeadlessAdapters # rubocop:disable Metrics/ModuleLength
    UNSANDBOXED_CODING_ENV = "RUBY_AGENT_UNSANDBOXED_CODING"

    PROVIDERS = {
      cursor: { bin_env: "CURSOR_AGENT_BIN", default_bin: "agent", model_env: "CURSOR_AGENT_MODEL",
                label: "Cursor agent" },
      antigravity: { bin_env: "AGY_BIN", default_bin: "agy", model_env: "AGY_MODEL",
                     label: "Antigravity" },
      opencode: { bin_env: "OPENCODE_BIN", default_bin: "opencode", model_env: "OPENCODE_MODEL",
                  label: "OpenCode" }
    }.freeze

    ROUTING_SCHEMA = {
      "type" => "object",
      "properties" => {
        "primary_skill" => { "type" => "string" },
        "secondary_skills" => { "type" => "array", "items" => { "type" => "string" } },
        "reason" => { "type" => "string" }
      },
      "required" => %w[primary_skill secondary_skills reason]
    }.freeze

    INSTRUCTIONS = <<~TEXT
      You are the skill-routing agent for a Ruby/Rails engineering repository.
      Route the task to the smallest set of applicable skills.
      Select exactly one primary_skill from the registry.
      Select secondary_skills only for real dependent constraints.
      Do not invent skill names or treat keyword overlap as ownership.
      Keep authentication, authorization, security, persistence, and execution boundaries distinct.
      Do not call tools. Return JSON only:
      {"primary_skill":"registered-skill","secondary_skills":["registered-skill"],"reason":"brief ownership rationale"}
      The expected routing answer is not provided.

      Registered skills:
      %<skills>s

      Routing contract:
      %<router>s

      Task:
      %<task>s
    TEXT

    module_function

    def coding(provider)
      spec = provider_spec(provider)
      require_unsandboxed_opt_in!(spec)
      model = required_model(spec)
      context = File.read(ENV.fetch("RUBY_AGENT_CONTEXT_FILE"), encoding: "UTF-8")
      command = coding_command(provider, binary(spec), model, context)
      stdout, stderr, status = run(command, coding_stdin(provider, context))
      warn stderr unless stderr.to_s.empty?
      warn_for(provider, stdout)
      exit(status.exitstatus || 1)
    end

    def routing(provider)
      spec = provider_spec(provider)
      model = required_model(spec)
      loaded = payload
      command = routing_command(provider, binary(spec), model, loaded.fetch(:prompt))
      prompt = loaded.fetch(:prompt)
      stdout, stderr, status = run(command, routing_stdin(provider, prompt))
      fail_routing(spec, status, stderr) unless status.success?
      text = routing_text(provider, stdout)
      write_result(loaded, text, provider, model)
    end

    def provider_spec(provider)
      PROVIDERS.fetch(provider) { raise ArgumentError, "unknown headless provider #{provider}" }
    end

    def require_unsandboxed_opt_in!(spec)
      return if ENV[UNSANDBOXED_CODING_ENV] == "1"

      abort "#{spec[:label]} coding runs without OS-level isolation. " \
            "Set #{UNSANDBOXED_CODING_ENV}=1 only inside a disposable container or VM " \
            "with no host credentials, sensitive mounts, or unneeded network access."
    end

    def required_model(spec)
      model = ENV[spec[:model_env]].to_s.strip
      abort "#{spec[:model_env]} must be set to a #{spec[:label]} model id" if model.empty?

      model
    end

    def binary(spec)
      ENV.fetch(spec[:bin_env], spec[:default_bin])
    end

    def fail_routing(spec, status, stderr)
      abort "#{spec[:label]} routing request failed: #{status.exitstatus}: #{stderr}"
    end

    def run(command, stdin)
      Open3.capture3(*command, stdin_data: stdin)
    end

    def coding_command(provider, bin, model, context)
      case provider
      when :cursor then cursor_coding(bin, model)
      when :antigravity then antigravity_coding(bin, model, context)
      when :opencode then opencode_coding(bin, model, context)
      end
    end

    def routing_command(provider, bin, model, prompt)
      case provider
      when :cursor then cursor_routing(bin, model)
      when :antigravity then antigravity_routing(bin, model, prompt)
      when :opencode then opencode_routing(bin, model, prompt)
      end
    end

    def coding_stdin(provider, context)
      provider == :cursor ? context : ""
    end

    def routing_stdin(provider, prompt)
      provider == :cursor ? prompt : ""
    end

    def cursor_coding(bin, model)
      [bin, "--print", "--output-format", "json", "--model", model,
       "--force", "--trust", "--sandbox", "disabled",
       "--workspace", workspace]
    end

    def cursor_routing(bin, model)
      [bin, "--print", "--output-format", "json", "--model", model,
       "--mode", "ask", "--trust", "--sandbox", "enabled"]
    end

    def antigravity_coding(bin, model, context)
      [bin, "--print", "--output-format", "json", "--model", model,
       "--mode", "accept-edits", "--dangerously-skip-permissions",
       "--disable-slash-commands", "--", context]
    end

    def antigravity_routing(bin, model, prompt)
      [bin, "--print", "--output-format", "json", "--model", model,
       "--disable-slash-commands", "--sandbox",
       "--json-schema", JSON.generate(ROUTING_SCHEMA), "--", prompt]
    end

    def opencode_coding(bin, model, context)
      [bin, "run", "--standalone", "--format", "json",
       "--model", model, "--auto", "--", context]
    end

    def opencode_routing(bin, model, prompt)
      [bin, "run", "--standalone", "--format", "json",
       "--model", model, "--", prompt]
    end

    def workspace
      path = ENV["RUBY_AGENT_WORKSPACE"].to_s
      path.empty? ? Dir.pwd : path
    end

    def warn_for(provider, stdout)
      case provider
      when :cursor then warn_cursor(stdout)
      when :antigravity then warn_antigravity(stdout)
      when :opencode then warn_opencode(stdout)
      end
    end

    def warn_cursor(stdout)
      envelope = JSON.parse(utf8(stdout))
      return unless envelope["is_error"]

      warn "cursor coding run reported an error: #{envelope['result']}"
    rescue JSON::ParserError
      warn "cursor coding run produced non-JSON output"
    end

    def warn_antigravity(stdout)
      envelope = JSON.parse(utf8(stdout))
      return if envelope["status"] == "SUCCESS"

      warn "antigravity coding run reported #{envelope['status']}: #{envelope['error']}"
    rescue JSON::ParserError
      warn "antigravity coding run produced non-JSON output"
    end

    def warn_opencode(stdout)
      errors = error_events(stdout)
      warn "opencode coding run reported an error: #{errors}" unless errors.empty?
    rescue JSON::ParserError
      warn "opencode coding run produced non-JSON output"
    end

    def error_events(stdout)
      json_lines(stdout).select { |event| event["type"] == "error" }
    end

    def prompt(task, router, skills)
      format(INSTRUCTIONS, skills: skills.join(", "), router: router, task: task)
    end

    def payload
      task = File.read(ENV.fetch("RUBY_AGENT_ROUTING_PROMPT_FILE"), encoding: "UTF-8")
      router = File.read(ENV.fetch("RUBY_AGENT_ROUTING_ROUTER_FILE"), encoding: "UTF-8")
      manifest = load_manifest
      skills = manifest.fetch("skills").keys
      { prompt: prompt(task, router, skills), skills: skills }
    end

    def write_result(payload, content, provider, model)
      selected = JSON.parse(strip_fence(content))
      primary, secondary, reason = validate_selection(selected)
      check_skills(payload.fetch(:skills), primary, secondary)
      File.write(result_path, document(primary, secondary, reason, provider, model))
    end

    def routing_text(provider, stdout)
      case provider
      when :cursor then cursor_text(stdout)
      when :antigravity then antigravity_text(stdout)
      when :opencode then opencode_text(stdout)
      end
    end

    def cursor_text(stdout)
      envelope = JSON.parse(utf8(stdout))
      abort "cursor routing request errored: #{envelope}" if envelope["is_error"]

      envelope.fetch("result").to_s
    end

    def antigravity_text(stdout)
      envelope = JSON.parse(utf8(stdout))
      failed = envelope["status"] != "SUCCESS"
      if failed
        abort "antigravity routing request errored: #{envelope['error'] || envelope['status']}"
      end
      return JSON.generate(envelope.fetch("structured_output")) if envelope["structured_output"]

      envelope.fetch("response").to_s
    end

    def opencode_text(stdout)
      events = json_lines(stdout)
      errors = events.select { |event| event["type"] == "error" }
      abort "opencode routing request errored: #{errors}" unless errors.empty?

      events.filter_map { |event| event.dig("part", "text") if event["type"] == "text" }.join
    end

    def check_skills(registry, primary, secondary)
      abort "primary_skill must be registered" unless registry.include?(primary)
      unknown = (secondary - registry).empty?
      abort "secondary_skills contains unknown skill" unless unknown
      abort "secondary_skills contains primary_skill" if secondary.include?(primary)
    end

    def document(primary, secondary, reason, provider, model)
      body = {
        "protocol_version" => ENV.fetch("RUBY_AGENT_ROUTING_PROTOCOL_VERSION", "1").to_i,
        "case_id" => ENV.fetch("RUBY_AGENT_ROUTING_CASE_ID"),
        "primary_skill" => primary,
        "secondary_skills" => secondary,
        "reason" => reason,
        "metadata" => { "provider" => provider.to_s, "model" => model }
      }
      "#{JSON.pretty_generate(body)}\n"
    end

    def load_manifest
      YAML.safe_load(
        File.read(ENV.fetch("RUBY_AGENT_ROUTING_MANIFEST_FILE"), encoding: "UTF-8"),
        permitted_classes: [],
        aliases: false
      )
    end

    def result_path
      ENV.fetch("RUBY_AGENT_ROUTING_RESULT_FILE")
    end

    def json_lines(stdout)
      utf8(stdout).lines.filter_map { |line| JSON.parse(line) unless line.strip.empty? }
    end

    def strip_fence(content)
      content.to_s.strip.sub(/\A```(?:json)?\n/, "").delete_suffix("\n```")
    end

    def utf8(string)
      retagged = string.to_s.dup.force_encoding("UTF-8")
      retagged.valid_encoding? ? retagged : retagged.scrub
    end

    def validate_selection(selected)
      abort "routing response must be a JSON object" unless selected.is_a?(Hash)

      primary = selected["primary_skill"]
      abort "primary_skill must be a non-empty string" unless non_empty_string?(primary)

      secondary = selected["secondary_skills"]
      abort "secondary_skills must be an array of strings" unless string_array?(secondary)

      reason = selected["reason"]
      abort "reason must be a non-empty string" unless non_empty_string?(reason)

      [primary, secondary.uniq, reason]
    end

    def string_array?(value)
      value.is_a?(Array) && value.all?(String)
    end

    def non_empty_string?(value)
      value.is_a?(String) && !value.strip.empty?
    end
  end
end
