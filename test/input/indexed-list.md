---
# indexed-list.md
# Covers: list of maps indexed access ($creator.1.text$, $creator.2.text$).
# All items accessible individually, first item also without index.
#
# Expected result:
#   $creator.text$   = "Jane Doe"   (first item shortcut)
#   $creator.1.text$ = "Jane Doe"
#   $creator.2.text$ = "John Smith"
#   $creator.3.text$ = "Alice Brown"
title: My Book Title
creator:
  - role: author
    text: Jane Doe
  - role: editor
    text: John Smith
  - role: illustrator
    text: Alice Brown
frontmatter:
  - templates/contributors
---

Body text.
