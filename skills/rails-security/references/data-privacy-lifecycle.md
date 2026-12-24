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

## Detailed controls

### Collection and consent

- Collect only data required for the stated purpose.
- Make collection points and consent boundaries explicit.
- Avoid hidden tracking or secondary use without authorization.

### Storage and access

- Encrypt or protect sensitive data at rest and in transit.
- Restrict access by role and tenant.
- Avoid storing derived personal data when the source can be queried.
- Keep secrets and personal data out of logs, errors, and analytics.

### Retention and deletion

- Define retention periods per data class.
- Implement deletion and anonymization as explicit, tested workflows.
- Propagate deletion to jobs, caches, exports, backups where feasible.
- Record deletion completion for audit without retaining unnecessary data.

### Third-party and integrations

- Review data sharing with external services.
- Keep provider data retention and deletion obligations explicit.
- Avoid sending more data than the integration requires.

### Testing and verification

- Test allowed and forbidden access.
- Test retention expiry and deletion completion.
- Test anonymization output for re-identification risk.
- Review privacy controls during security review.

## Failure modes

- Collecting more data than needed.
- Leaving personal data in logs or caches.
- Incomplete deletion across systems.
- Treating anonymization as irreversible without analysis.
- Scattering privacy controls in ad hoc conditionals.
