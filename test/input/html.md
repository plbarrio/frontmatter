---
# html.md
# Covers: html format — uses .html template extension.
# This test is run with -t html by the Makefile (filename = html).
#
# Expected result: html output with copyright div before body.
title: My Book Title
copyright:
  - owner: Jane Doe
    year: 2026
publisher: Editorial Example
rights: "© 2026 Jane Doe. All rights reserved."
frontmatter:
  - templates/copyright
---

Body text.
