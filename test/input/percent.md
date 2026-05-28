---
# percent.md
# Covers: % character in variable values does not break Lua pattern matching.
# substitute() uses plain string search to avoid this issue.
#
# Expected result: copyright page with % rendered literally.
title: My Book Title
copyright:
  - owner: "Jane Doe (50%) and John Smith (50%)"
    year: 2026
publisher: Editorial Example
isbn: "000-0-00-000000-0"
rights: "© 2026 Jane Doe. All rights reserved."
frontmatter:
  - templates/copyright
---

Body text.
