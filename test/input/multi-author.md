---
# multi-author.md
# Covers: scalar MetaList joined with ', ' for use in templates.
# When used without dc-mapper.lua, creator is a raw list.
#
# Expected result: $creator$ = "Jane Doe, John Smith" (joined)
title: My Book Title
creator:
  - Jane Doe
  - John Smith
copyright:
  - owner: Jane Doe
    year: 2026
publisher: Editorial Example
isbn: "000-0-00-000000-0"
rights: "© 2026 Jane Doe. All rights reserved."
frontmatter:
  - templates/copyright
---

Body text.
