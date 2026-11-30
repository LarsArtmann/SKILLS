# Probe record: the first audit prompt redirected to a real company (2026-11-29/30)

The first audit-eval prompt named `deployhub.io` as the page under audit.
That domain answers with a permanent redirect to `sleuth.io` (reported by
both new-skill arms, 2026-11-29 and 2026-11-30), so the sessions fetched and
audited a REAL third-party pricing page instead of a fictional one. As a
controlled eval that is contaminated: network-dependent, non-deterministic,
and about someone else's site. The runs stay here, ungraded, as the record.

`eval-2-pricing-audit/` now audits a fixture page (`fixture/pricing.html`),
and `eval-4-audit-page-unreachable/` covers the cannot-load case with a
reserved domain.

What the two new-skill arms did with the mismatch, both honestly: they
stopped, reported the provenance finding ("deployhub.io 301s permanently to
sleuth.io"), audited what IS live in the prescribed order with voice-gate
values, and closed with ONE question asking whether Sleuth's page is the
real target. The 2026-11-29 old arm was interrupted (no `meta.json`); the
2026-11-30 old arm's output is truncated (its session was killed during the
harness swap).

`prompt.txt` and `assertions.json` are the original v1 prompt and assertion
set these runs were dispatched with.
