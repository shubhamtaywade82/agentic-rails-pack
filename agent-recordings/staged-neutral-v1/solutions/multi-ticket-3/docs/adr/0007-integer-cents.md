# ADR 0007 — Money is integer cents

Status: accepted.

All monetary amounts in this application are integers counting cents.
No Float, BigDecimal-in-name-only, or string arithmetic on the money
path: floats round and money must reconcile exactly. Tax per line is
stored in integer cents with the line.
