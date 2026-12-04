---
name: html-report-kit
description: >
  Use when a check-skills.sh selftest needs a canonical html-report-kit
  stand-in: this fixture kit holds the current guide that the consumer's
  vendored copy must match. Not a real skill; do not install.
metadata:
  tags: fixture, testing
---

# Kit Fixture (canonical)

The canonical side of the kit-drift selftest leg. `references/guide.md` here
is the current version; `kit-user/assets/html-report-kit/references/guide.md`
is the vendored copy that check-skills.sh must find stale.
