---
# missing-template.md
# Covers: warning emitted to stderr when a template file is not found.
# Document body is still rendered normally.
#
# Expected result:
#   - body rendered normally
#   - stderr: [frontmatter] warning: template not found: "templates/nonexistent.tex"
title: My Book Title
frontmatter:
  - templates/nonexistent
---

Body text.
