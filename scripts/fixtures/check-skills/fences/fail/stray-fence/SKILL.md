---
name: stray-fence
description: >
  Use when verifying check 20's failure path on a selftest tree: this
  fixture's references/notes.md carries a stray bare four-backtick fence
  that swallows a heading, so the gate must fail on exactly that file
  with both findings while its labeled example blocks stay silent. Not a
  real skill; do not install.
metadata:
  tags: fixture, testing
---

# Stray-Fence Fixture (fail tree)

The defect lives in `references/notes.md`, not here. SKILL.md is clean, so
the only FAIL lines this tree produces are the two check-20 lines.
