---
name: stray-fence
description: >
  Use when verifying check 20's pass path on a selftest tree: this is the
  fences/fail tree with its stray fence line removed. The labeled example
  blocks (markdown and yaml) that contain headings, and the bash blocks
  with # comments, stay, and the gate must pass. Not a real skill; do not
  install.
metadata:
  tags: fixture, testing
---

# Stray-Fence Fixture (pass tree)

The fail tree of this fixture has a stray four-backtick line in
`references/notes.md`; this tree is the same file without it.
