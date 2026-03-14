--[[
  frontmatter.lua - Inserts front and back matter pages from format-specific
  template files. Configured via YAML frontmatter and backmatter fields.
  Substitutes any YAML metadata field, including nested ones (e.g. $copyright.owner$).
  Works standalone or combined with dc-mapper.lua (run dc-mapper first).

  USAGE:
    pandoc --lua-filter=dc-mapper.lua --lua-filter=frontmatter.lua ...

  YAML:
    frontmatter:
      - templates/dedication
      - templates/copyright
    backmatter:
      - templates/colophon

  frontmatter and backmatter can also be a single string:
    frontmatter: templates/dedication

  Each entry is a path without extension. The format extension is appended
  automatically: .tex for latex, .ctx for context, .typ for typst, .html for html.

  Template files can reference any YAML metadata field using $field$ syntax,
  including nested fields: $copyright.owner$, $copyright.year$.

  For list fields containing a single map (e.g. copyright with owner/year),
  the first item is used for nested access. Scalar lists are joined with ', '.

  TEMPLATE SEARCH PATH:
    Template files are searched in PANDOC_STATE.resource_path, which defaults
    to {'.'}. Add directories via --resource-path or in defaults.yaml:

      resource-path:
        - .
        - /path/to/shared/templates

    Pandoc does not expose a built-in search function for Lua filters, so
    frontmatter.lua iterates resource_path manually. The first matching file
    is used. If not found in any directory, a warning is emitted to stderr.

  SUPPORTED FORMATS: latex, context, typst, html
  NOT SUPPORTED: docx (no raw fragment insertion in Pandoc's docx writer)
]]

local ext = { latex = 'tex', context = 'ctx', typst = 'typ', html = 'html' }

local function read_file(p)
  local f = io.open(p, 'r')
  if not f then return nil end
  local c = f:read('*a'); f:close(); return c
end

--- find_template: searches for a template file in PANDOC_STATE.resource_path.
-- Pandoc does not expose a built-in search function for Lua filters, so we
-- iterate resource_path manually. The first matching file is returned.
-- resource_path defaults to {'.'} (cwd). Extend it via --resource-path or
-- in defaults.yaml:
--
--   resource-path:
--     - .
--     - /path/to/shared/templates
--
-- Falls back to trying path as-is (absolute or relative to cwd).
-- @param path string   path with extension (e.g. 'templates/dedication.tex')
-- @return string|nil   full path to the file, or nil if not found
local function find_template(path)
  for _, dir in ipairs(PANDOC_STATE.resource_path) do
    local full = dir .. '/' .. path
    if io.open(full, 'r') then
      return full
    end
  end
  -- fallback: try path as-is (absolute or relative to cwd)
  if io.open(path, 'r') then
    return path
  end
  return nil
end

--- flatten_meta: recursively flattens pandoc.Meta into a string key/value table.
-- Handles string, Inlines, Blocks, boolean, Meta/table, and List types.
-- List of scalars: joined with ', ' -> $author$ = "Jane Doe, John Smith"
-- List of maps: first item recursed -> $copyright.owner$, $copyright.year$
-- Nested maps: flattened with dot notation -> $copyright.owner$
local function flatten_meta(meta, prefix)
  local vars = {}
  for k, v in pairs(meta) do
    local key = prefix and (prefix .. '.' .. k) or k
    local t = pandoc.utils.type(v)
    if t == 'string' or t == 'Inlines' or t == 'Blocks' or t == 'boolean' then
      vars[key] = pandoc.utils.stringify(v)
    elseif t == 'Meta' or t == 'table' then
      for k2, v2 in pairs(flatten_meta(v, key)) do
        vars[k2] = v2
      end
    elseif t == 'List' then
      local first = v[1]
      if first and (pandoc.utils.type(first) == 'Meta' or pandoc.utils.type(first) == 'table') then
        -- list of maps: recurse into first item for nested access
        for k2, v2 in pairs(flatten_meta(first, key)) do
          vars[k2] = v2
        end
      else
        -- list of scalars: join with ', '
        local items = {}
        for _, item in ipairs(v) do
          table.insert(items, pandoc.utils.stringify(item))
        end
        vars[key] = table.concat(items, ', ')
      end
    end
  end
  return vars
end

--- substitute: replaces $key$ placeholders in content with values from vars.
-- Uses plain string search to avoid Lua pattern issues with UTF-8 content.
local function substitute(content, vars)
  for k, v in pairs(vars) do
    local placeholder = '$' .. k .. '$'
    local result = {}
    local i = 1
    while true do
      local s, e = string.find(content, placeholder, i, true)
      if not s then
        table.insert(result, content:sub(i))
        break
      end
      table.insert(result, content:sub(i, s - 1))
      table.insert(result, v)
      i = e + 1
    end
    content = table.concat(result)
  end
  return content
end

--- to_string_list: normalizes a meta value to a list of strings.
-- Handles both a single value (string, Inlines) and a MetaList.
-- Allows frontmatter/backmatter to be either a single string or a list.
local function to_string_list(val)
  if not val then return {} end
  local t = pandoc.utils.type(val)
  if t == 'List' then
    return pandoc.List(val):map(pandoc.utils.stringify)
  else
    return { pandoc.utils.stringify(val) }
  end
end

--- build_pages: reads template files and returns a list of RawBlocks.
-- Each entry in list is a path without extension (e.g. 'templates/dedication').
-- Searches each path in PANDOC_STATE.resource_path via find_template.
-- Warns to stderr if the format is unsupported or a template file is not found.
local function build_pages(list, vars)
  local blocks = pandoc.Blocks({})
  if not list then return blocks end
  for _, name in ipairs(to_string_list(list)) do
    local ext_str = ext[FORMAT]
    if not ext_str then
      io.stderr:write(
        '[frontmatter] warning: unsupported format "' .. FORMAT ..
        '", skipping "' .. name .. '"\n'
      )
    else
      local p = name .. '.' .. ext_str
      local full = find_template(p)
      if full then
        local content = read_file(full)
        blocks:insert(pandoc.RawBlock(FORMAT, substitute(content, vars)))
      else
        io.stderr:write(
          '[frontmatter] warning: template not found: "' .. p ..
          '" (searched resource-path: ' ..
          table.concat(PANDOC_STATE.resource_path, ', ') .. ')\n'
        )
      end
    end
  end
  return blocks
end

function Pandoc(doc)
  local vars  = flatten_meta(doc.meta)
  local front = build_pages(doc.meta.frontmatter, vars)
  local back  = build_pages(doc.meta.backmatter, vars)

  if #front > 0 then doc.blocks = front .. doc.blocks end
  if #back  > 0 then doc.blocks = doc.blocks .. back  end

  return doc
end
