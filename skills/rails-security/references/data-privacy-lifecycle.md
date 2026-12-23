# Data privacy lifecycle

Load this when a feature collects, stores, processes, caches, exports, or deletes personal data.

## Classification and minimization

- Classify data by sensitivity before choosing storage, logging, caching, and retention rules.
- Collect only the data the feature needs; avoid speculative collection.
- Keep personal data out of logs, error reports, URLs, caches, and analytics unless explicitly required.
- Separate identity, profile, and behavioral data when their lifecycles differ.

## Retention and deletion

- Define retention periods and deletion triggers for every personal-data store.
- Ensure deletion reaches database rows, jobs, caches, logs, exports, backups where applicable, and derived aggregates.
- Make deletion and anonymization idempotent and auditable.
- Test deletion paths, including async jobs and partial failures.

## Propagation and boundaries

- Keep privacy controls explicit at controller, service, job, cache, and export boundaries.
- Do not let background jobs or events widen data access beyond the original request scope.
- Review third-party integrations for data sharing and retention.
- Keep audit trails without retaining unnecessary personal data.

## Testing and review

- Test both allowed and forbidden data access.
- Test retention expiry and deletion completion.
- Test anonymization output for re-identification risk.
- Review privacy controls during security review, not only at release.

## Review checklist

- [ ] data classification and minimization are explicit
- [ ] retention and deletion paths cover jobs, caches, logs, and exports
- [ ] sensitive values are not logged or leaked
- [ ] anonymization/deletion is tested
- [ ] privacy controls are auditable
