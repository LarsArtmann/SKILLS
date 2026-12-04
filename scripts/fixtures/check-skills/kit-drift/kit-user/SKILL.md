---
name: kit-user
description: >
  Use when a check-skills.sh selftest needs a consumer of html-report-kit
  whose vendored copy is stale: the gate must fail on exactly the kit-drift
  check. Not a real skill; do not install.
metadata:
  tags: fixture, testing
---

# Kit User Fixture

This skill consumes html-report-kit through `./assets/html-report-kit/`, so
`scripts/sync-html-kit.sh` lists it as a consumer. Its vendored
`references/guide.md` is deliberately one version behind the canonical kit.
