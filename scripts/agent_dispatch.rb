#!/usr/bin/env ruby
# frozen_string_literal: true

# Bounded agent dispatcher for the autonomous engineering platform (Batch 3).
#
# One entry point for the three agent roles (issue-triage, ci-investigator,
# pr-reviewer). The dispatcher is the single place where the platform's
# bounded-autonomy rules are enforced, so the workflows stay thin:
#
#   1. Fail-safe: if no agent command is configured, exit 0 with a clear
#      "skipped" message. A missing agent never fails a gate and never
#      blocks a human. (The platform pattern's fail-safe rule.)
#   2. Sanitize: strip secret-shaped strings from the payload before it
#      reaches the prompt. Agents never see credentials.
#   3. Bound: cap attempts (3 by default), wall clock (15 minutes), and
#      output size. Each attempt is a bounded spawn: a watchdog kills the
#      child's process group after AGENT_TIMEOUT seconds, so a hung agent
#      cannot outlive the documented wall clock. Escalate — exit 1 with an
#      actionable message — when a limit is reached. Silent failure is
#      unacceptable.
#   4. Audit: append one JSON line per attempt to the audit log so every
#      prompt, exit code, and duration is reviewable. The audit log is
#      append-only from the agent's perspective; the agent cannot rewrite
#      its own history because the dispatcher owns the file handle.
#
# Usage (from a GitHub Actions step):
#   ruby scripts/agent_dispatch.rb --role issue-triage \
#     --payload payload.json --audit-log "$GITHUB_STEP_SUMMARY"
#
# Environment:
#   AGENT_COMMAND      required to run; unset => skip (exit 0)
#   AGENT_MAX_ATTEMPTS default 3
#   AGENT_TIMEOUT      default 900 seconds (15 minutes)

require "json"
require "open3"
require "optparse"
require "securerandom"
require "shellwords"
require "time"

ROLES = %w[issue-triage ci-investigator pr-reviewer].freeze

ROLE_PROMPTS = {
  "issue-triage" => <<~PROMPT,
    You are the issue-triage agent for agentic-rails-pack.
    Categorize the issue (bug, feature, documentation, benchmark, question),
    label it with the closest existing labels, identify priority
    (low/medium/high/urgent), and list any missing information a reproducer
    would need. Post one structured comment. Do not change code.
  PROMPT
  "ci-investigator" => <<~PROMPT,
    You are the ci-investigator agent for agentic-rails-pack.
    Read the sanitized failure summary, identify the most likely root cause,
    and propose a bounded fix as a diff in a comment. Do not push branches,
    do not open pull requests, do not modify repository state: you propose,
    a human applies. If you cannot identify a root cause, say so plainly.
  PROMPT
  "pr-reviewer" => <<~PROMPT,
    You are the pr-reviewer agent for agentic-rails-pack.
    Review the diff for correctness, edge cases, and missing tests. Post
    advisory comments only. You never approve, never request changes
    through the review API, and never merge: required reviews come from
    CODEOWNERS, not from you. If the diff touches .github/ or scripts/,
    flag it for mandatory human review of the CI security surface.
  PROMPT
}.freeze

# Secret-shaped patterns stripped from payloads before they reach a prompt.
SANITIZE_PATTERNS = [
  /ghp_[A-Za-z0-9]{20,}/,        # GitHub classic PAT
  /gho_[A-Za-z0-9]{20,}/,        # GitHub OAuth
  /ghu_[A-Za-z0-9]{20,}/,        # GitHub user token
  /ghs_[A-Za-z0-9]{20,}/,        # GitHub server token
  /github_pat_[A-Za-z0-9_]{20,}/, # GitHub fine-grained PAT
  /AKIA[0-9A-Z]{16}/, # AWS access key id
  /-----BEGIN [A-Z ]*PRIVATE KEY-----/, # private key material
  /Bearer\s+[A-Za-z0-9\-_.]{20,}/, # bearer tokens
].freeze

options = { role: nil, payload: nil, audit_log: nil }
OptionParser.new { |opts|
  opts.banner = "usage: ruby scripts/agent_dispatch.rb --role ROLE --payload PATH " \
                "[--audit-log PATH]"
  opts.on("--role ROLE", ROLES, "agent role: #{ROLES.join(' | ')}") { |v| options[:role] = v }
  opts.on("--payload PATH", "path to the JSON event payload") { |v| options[:payload] = v }
  opts.on("--audit-log PATH", "append-only audit log (JSON lines)") { |v| options[:audit_log] = v }
}.parse!

abort "usage: --role is required (#{ROLES.join(' | ')})" if options[:role].nil?
abort "usage: --payload is required" if options[:payload].nil?

role = options.fetch(:role)
payload_path = File.expand_path(options.fetch(:payload))
max_attempts = ENV.fetch("AGENT_MAX_ATTEMPTS", "3").to_i
timeout_seconds = ENV.fetch("AGENT_TIMEOUT", "900").to_i
command = ENV["AGENT_COMMAND"].to_s

def sanitize(text)
  SANITIZE_PATTERNS.each { |pattern| text = text.gsub(pattern, "[REDACTED]") }
  text
end

def audit_write(path, entry)
  return if path.nil? || path.empty?

  File.open(File.expand_path(path), "a") do |f|
    f.flock(File::LOCK_EX)
    f.puts(JSON.generate(entry))
    f.flock(File::LOCK_UN)
  end
rescue Errno::EACCES, Errno::ENOENT
  # The audit log location must be writable; if it is not, say so loudly
  # rather than silently losing the audit trail.
  warn("agent_dispatch: audit log not writable: #{path}")
end

# Bounded spawn for one attempt, modelled on ChangeVerifier::CommandRunner:
# process-group spawn, concurrent stdout/stderr draining, and a watchdog
# that kills the whole child process group when the wall clock expires.
AttemptResult = Struct.new(:stdout, :stderr, :status, :timed_out)

def run_attempt(prompt, command, timeout)
  result = AttemptResult.new(+"", +"", nil, false)
  spawn_with_watchdog(prompt, command, timeout, result)
  result
end

# Process-group spawn under /bin/sh with concurrent stdout/stderr draining
# and a watchdog that kills the whole child process group on expiry.
# Sets result.timed_out when the wall clock expires.
def spawn_with_watchdog(prompt, command, timeout, result)
  Open3.popen3({ "AGENT_PROMPT" => prompt }, "/bin/sh", "-c", command,
               pgroup: true) do |stdin, out, err, wait|
    stdin.close
    readers = drain_pipes(out, err, result)
    result.timed_out = wait.join(timeout).nil?
    terminate(wait) if result.timed_out
    readers.each { |reader| reader.join(5) }
    result.status = wait.value
  end
end

# Both pipes must drain concurrently; draining them sequentially can
# deadlock on a chatty child (mirrors ChangeVerifier::CommandRunner).
def drain_pipes(out, err, result)
  [drain(out, result.stdout), drain(err, result.stderr)]
end

def drain(io, buffer)
  Thread.new do # rubocop:disable ThreadSafety/NewThread -- per-call readers, no shared state
    io.each_line { |line| buffer << line }
  rescue IOError
    nil
  end
end

def terminate(wait)
  signal_group("TERM", wait.pid)
  return if wait.join(5)

  signal_group("KILL", wait.pid)
end

def signal_group(signal, pid)
  Process.kill(signal, -pid)
rescue Errno::ESRCH, Errno::EPERM
  nil
end

# A process killed by a signal has a nil exitstatus; 128 + termsig keeps
# such an attempt unmistakably non-zero instead of reading as success.
def exit_code_for(status)
  status.exitstatus || (128 + status.termsig.to_i)
end

# --- Fail-safe: no agent configured => skip, never fail ------------------
if command.empty?
  reason = "AGENT_COMMAND is not configured; #{role} skipped (fail-safe)"
  puts reason
  audit_write(options[:audit_log],
              "ts" => Time.now.utc.iso8601, "role" => role, "event" => "skipped",
              "reason" => reason, "attempts" => 0)
  exit 0
end

abort "payload file not found: #{payload_path}" unless File.file?(payload_path)

raw_payload = File.read(payload_path, encoding: "UTF-8")
sanitized_payload = sanitize(raw_payload)

# Validate the payload is JSON before handing it to an agent; a malformed
# payload is an escalation condition, not a retry condition.
begin
  JSON.parse(sanitized_payload)
rescue JSON::ParserError => e
  audit_write(options[:audit_log],
              "ts" => Time.now.utc.iso8601, "role" => role, "event" => "escalated",
              "reason" => "payload is not valid JSON: #{e.message}", "attempts" => 0)
  abort("agent_dispatch: payload is not valid JSON: #{e.message}")
end

prompt = "#{ROLE_PROMPTS.fetch(role)}\n--- sanitized payload ---\n#{sanitized_payload}\n"

attempt = 0
started_at = Process.clock_gettime(Process::CLOCK_MONOTONIC)

begin
  attempt += 1
  puts("agent_dispatch: #{role} attempt #{attempt}/#{max_attempts}")

  # AGENT_COMMAND is a shell command line: run it through /bin/sh -c with
  # the sanitized prompt exported as AGENT_PROMPT, under a per-attempt
  # wall-clock watchdog.
  run = run_attempt(prompt, command, timeout_seconds)
  exit_code = exit_code_for(run.status)

  duration = (Process.clock_gettime(Process::CLOCK_MONOTONIC) - started_at).round(3)

  audit_write(options[:audit_log],
              "ts" => Time.now.utc.iso8601, "role" => role, "event" => "attempt",
              "attempt" => attempt, "exit_code" => exit_code,
              "timed_out" => run.timed_out, "duration_seconds" => duration,
              "stdout_bytes" => run.stdout.bytesize, "stderr_bytes" => run.stderr.bytesize)

  if run.timed_out
    warn("agent_dispatch: attempt #{attempt} exceeded #{timeout_seconds}s wall clock; terminated")
    raise("agent attempt #{attempt} timed out after #{timeout_seconds}s")
  end

  if run.status.success?
    # Cap the output the workflow exposes; an agent that emits megabytes is
    # a runaway, not a helper.
    if run.stdout.bytesize > 1_000_000
      warn("agent_dispatch: output exceeds 1MB; truncated")
      run.stdout = run.stdout[0, 1_000_000]
    end
    puts(run.stdout)
    exit(0)
  end

  warn("agent_dispatch: attempt #{attempt} failed (exit #{exit_code})")
  # Always raise on failure so the rescue block owns the retry-or-escalate
  # decision. Without this, a failed attempt falls through the begin block
  # and the dispatcher would exit 0 — a silent failure.
  raise("agent attempt #{attempt} failed with exit #{exit_code}")
rescue StandardError => e
  duration = (Process.clock_gettime(Process::CLOCK_MONOTONIC) - started_at).round(3)
  if duration > timeout_seconds
    audit_write(options[:audit_log],
                "ts" => Time.now.utc.iso8601, "role" => role, "event" => "escalated",
                "reason" => "timeout after #{duration}s (limit #{timeout_seconds}s)",
                "attempts" => attempt)
    abort("agent_dispatch: #{role} exceeded #{timeout_seconds}s wall clock; escalating")
  end
  if attempt >= max_attempts
    audit_write(options[:audit_log],
                "ts" => Time.now.utc.iso8601, "role" => role, "event" => "escalated",
                "reason" => e.message, "attempts" => attempt)
    abort("agent_dispatch: #{role} exhausted #{max_attempts} attempts; escalating: #{e.message}")
  end
  # Bounded backoff between attempts: 2^attempt seconds, capped at 30.
  backoff = [(2**attempt), 30].min
  warn("agent_dispatch: retrying in #{backoff}s")
  sleep(backoff)
  retry
end
