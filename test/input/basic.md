---
# basic.md
# Covers: frontmatter and backmatter insertion in latex format.
#
# Expected result: latex output with dedication before body
# and colophon after body.
title: My Book Title
dedication: My dear friend
publisher: Editorial Example
date: 2026
rights: "© 2026 Jane Doe. All rights reserved."
frontmatter:
  - templates/dedication
backmatter:
  - templates/colophon
---

Body text.
