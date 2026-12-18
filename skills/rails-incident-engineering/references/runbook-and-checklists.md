# Incident Runbooks, Evidence Tasks, and Review Checklists

Load when writing executable incident evidence tasks, postmortem follow-up matrices, or detailed incident readiness checklists.

## Reference example

Executable first-five-minute runbook script collecting exact failure, latency, queue, and deploy evidence:

```ruby
# lib/tasks/incident.rake
namespace :incident do
  desc "Collect first-five-minute evidence for a suspected payment incident"
  task evidence: :environment do
    since = 1.hour.ago

    puts "failed charges (last hour): #{Charge.failed.where(updated_at: since..).count}"
    puts "provider latency p95:       #{Metrics.p95("provider.request", since..)}"
    puts "sidekiq queue depth:         #{Sidekiq::Queue.new("billing").size}"
    puts "recent deploys:              #{Deploy.where(created_at: since..).pluck(:sha).join(", ")}"
  end
end
# bin/rails incident:evidence > evidence.txt
```

## Full operational checklist

- Inspect repository observability (`rails-observability`), reliability (`rails-reliability-engineering`), and runtime conventions.
- Verify onset, severity, correlation IDs, scrubbed sensitive fields, discriminating hypotheses, bounded/reversible mitigation with exit paths, SLI-backed recovery verification, durable timeline timestamps, and owned post-incident actions.
