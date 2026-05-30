---
# multi-map.md
# Covers: list of maps where multiple items share the same field key.
# $creator.text$ joins all values with ', ', not just the first.
#
# Expected: $creator.text$ = "Jane, John"
title: My Book Title
creator:
  - role: author
    text: Jane
  - role: author
    text: John
frontmatter:
  - templates/contributors
---

Body text.
