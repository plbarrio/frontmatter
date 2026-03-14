# frontmatter.lua

Pandoc Lua filter that inserts front and back matter pages from format-specific
template files. Template files can reference any YAML metadata field using
`$field$` syntax.

Works standalone or combined with `dc-mapper.lua` (run `dc-mapper` first).

## Requirements

Pandoc >= 2.19.1

## Usage

```sh
# standalone
pandoc --lua-filter=frontmatter.lua input.md -o output.pdf

# combined with dc-mapper
pandoc --lua-filter=dc-mapper.lua \
       --lua-filter=frontmatter.lua \
       input.md -o output.pdf
```

## YAML

```yaml
frontmatter:
  - templates/dedication
  - templates/copyright
backmatter:
  - templates/colophon
```

`frontmatter` and `backmatter` can also be a single string:

```yaml
frontmatter: templates/dedication
```

Each entry is a path **without extension**. The format extension is appended
automatically.

## Supported formats

| Format  | Extension |
|---|---|
| latex   | .tex      |
| context | .ctx      |
| typst   | .typ      |
| html    | .html     |

**Not supported:** docx (Pandoc's docx writer does not support raw fragment insertion).

Templates for unsupported formats are skipped with a warning to stderr.

## Template variables

Any YAML metadata field is available as `$field$`:

```
$title$, $author$, $date$
```

Nested fields use dot notation:

```yaml
copyright:
  - owner: Jane Doe
    year: 2026
```

```
$copyright.owner$, $copyright.year$
```

Scalar lists are joined with `, `:

```yaml
creator:
  - role: author
    text: Jane Doe
  - role: author
    text: John Smith
```

```
$creator$ → Jane Doe, John Smith
```

When combined with `dc-mapper.lua`, normalized variables like `$author$`,
`$title$`, `$abstract$` are available directly.

## Template path

Template paths are relative to the **working directory** where pandoc is
invoked, not the location of the document.

## Warnings

Missing template file:
```
[frontmatter] warning: template not found: "templates/dedication.tex"
```

Unsupported format:
```
[frontmatter] warning: unsupported format "docx", skipping "templates/dedication"
```

## Example

```yaml
title:
  - type: main
    text: The Art of Typesetting
creator:
  - role: author
    text: Jane Doe
copyright:
  - owner: Jane Doe
    year: 2026
frontmatter:
  - templates/dedication
  - templates/copyright
backmatter:
  - templates/colophon
```

`templates/copyright.tex`:
```tex
\begin{copyrightpage}
Copyright $copyright.year$ $copyright.owner$ \\
\end{copyrightpage}
```

`templates/dedication.html`:
```html
<div class="dedication">
  <p>For $dedication$</p>
</div>
```

## Tests

| File | What it covers |
|---|---|
| `basic.md` | frontmatter + backmatter, latex |
| `single-string.md` | frontmatter as single string |
| `nested.md` | nested map access ($copyright.owner$) |
| `multi-author.md` | scalar list joined with ', ' |
| `missing-template.md` | warning on missing file |
| `utf8.md` | UTF-8 content in template |
| `percent.md` | % in variable value |
| `html.md` | html format |

## Template search path

Template files are searched in `PANDOC_STATE.resource_path`, which defaults
to `{'.'}` (current working directory). Pandoc does not expose a built-in
search function for Lua filters, so `frontmatter.lua` iterates the path
manually — the first matching file is used.

Extend the search path via `--resource-path` on the command line:

```sh
pandoc --resource-path=.:templates --lua-filter=frontmatter.lua ...
```

Or in `defaults.yaml`:

```yaml
resource-path:
  - .
  - /path/to/shared/templates
```

This allows template files to live outside the working directory — for example
in a shared templates directory common to multiple books in the same project.

If a template is not found in any directory, a warning is emitted listing the
directories that were searched:

```
[frontmatter] warning: template not found: "templates/dedication.tex"
  (searched resource-path: ., /path/to/shared/templates)
```
