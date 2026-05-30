--[[
  frontmatter.lua - Inserts front and back matter pages from format-specific
  template files. Configured via YAML frontmatter and backmatter fields.
  Substitutes any YAML metadata field, including nested ones ($copyright.owner$).
  Works standalone or combined with dc-mapper.lua (run dc-mapper first).

  PROBLEM:
    Pandoc's --include-before-body (-B) and --include-in-header do not expand
    variables (issue #812, open since 2014). A copyright page or dedication
    included with -B cannot use $title$, $author$, or any metadata field.
    This filter solves the problem by substituting variables at the Lua level
    before rendering and inserting the result as RawBlock content.

  USAGE:
    pandoc --lua-filter=dc-mapper.lua --lua-filter=frontmatter.lua ...

  YAML:
    frontmatter:
      - templates/dedication
      - templates/copyright
    backmatter:
      - templates/colophon

  frontmatter and backmatter accept a single string or a list.

  Each entry is a path without extension. The format extension is appended
  automatically: .tex for latex, .ctx for context, .typ for typst, .html for html.

  Template files reference YAML metadata with $field$ syntax, including nested
  fields: $copyright.owner$, $copyright.year$.

  For list fields containing maps, the first item is used for nested access.
  Scalar lists are joined with ', ' -> $author$ = "Jane Doe, John Smith".

  Note: $value$ substitution is non-recursive — a substituted value containing
  $key$ will not be expanded further.

  TEMPLATE SEARCH PATH:
    Templates are searched in PANDOC_STATE.resource_path (default: {'.'}).
    Extend via --resource-path or defaults.yaml:

      resource-path:
        - .
        - /path/to/shared/templates

  SUPPORTED FORMATS: latex, context, typst, html
  NOT SUPPORTED: docx (Pandoc's docx writer does not support raw fragment insertion)

  REQUIRES: Pandoc >= 2.19.1
]]

local PREFIX = '[frontmatter]'
local EXTS   = { latex = 'tex', context = 'ctx', typst = 'typ', html = 'html' }

--- Load a template file, searching PANDOC_STATE.resource_path.
-- Uses pandoc.path.join for cross-platform path construction (/ vs \).
-- Falls back to path as-is for absolute or cwd-relative paths.
-- @param path  string  path with extension (e.g. 'templates/dedication.tex')
-- @return      string|nil  file content, or nil if not found
local function load_template(path)
  for _, dir in ipairs(PANDOC_STATE.resource_path) do
    local full_path = pandoc.path.join({ dir, path })
    local f = io.open(full_path, 'r')
    if f then
      local content = f:read('*a'); f:close(); return content
    end
  end
  local f = io.open(path, 'r')
  if f then
    local content = f:read('*a'); f:close(); return content
  end
  return nil
end

--- Flatten pandoc.Meta recursively into a string key/value table.
-- Keys use dot notation for nested fields: $copyright.owner$.
-- List of maps  → all items indexed ($author.1.text$, $author.2.text$)
--                 plus first item without index for convenience ($author.text$)
-- List of scalars → joined with ', ' (e.g. $author$ = "Jane, John")
-- @param meta    table   pandoc metadata (or nested map)
-- @param prefix  string  key prefix for nested recursion
-- @return        table   flat {key = string} table
local function flatten_meta(meta, prefix)
  local vars = {}
  for k, v in pairs(meta) do
    local key = prefix and (prefix .. '.' .. k) or k
    local t   = pandoc.utils.type(v)
    if t == 'Blocks' then
      vars[key] = pandoc.write(pandoc.Pandoc(v), FORMAT .. '-smart')
    elseif t == 'Inlines' then
      vars[key] = pandoc.write(pandoc.Pandoc({pandoc.Plain(v)}), FORMAT .. '-smart')
    elseif t == 'string' or t == 'boolean' then
      vars[key] = pandoc.utils.stringify(v)
    elseif t == 'Meta' or t == 'table' then
      for k2, v2 in pairs(flatten_meta(v, key)) do vars[k2] = v2 end
    elseif t == 'List' then
      local first = v[1]
      if first and (pandoc.utils.type(first) == 'Meta' or pandoc.utils.type(first) == 'table') then
        -- all items with index: $creator.1.text$, $creator.2.text$
        -- shortcut without index joins all values: $creator.text$ = "Jane, John"
        local collected = {}
        for i, item in ipairs(v) do
          for k2, v2 in pairs(flatten_meta(item, key .. '.' .. i)) do vars[k2] = v2 end
          for k2, v2 in pairs(flatten_meta(item, key)) do
            collected[k2] = collected[k2] and (collected[k2] .. ', ' .. v2) or v2
          end
        end
        for k2, v2 in pairs(collected) do vars[k2] = v2 end
      else
        vars[key] = table.concat(pandoc.List(v):map(pandoc.utils.stringify), ', ')
      end
    end
  end
  return vars
end

--- Replace $key$ placeholders in content with values from vars.
-- Uses plain string search to avoid Lua pattern issues with UTF-8 content
-- and special characters (%, ., (, )) in substitution values.
-- After substitution, any remaining $key$ placeholders have no matching
-- variable — they are removed and a warning is emitted to stderr.
-- @param content   string  template content
-- @param vars      table   flat {key = string} substitution table
-- @param template  string  template path, used in warning messages
-- @return          string  content with placeholders replaced or removed
local function substitute(content, vars, template)
  for k, v in pairs(vars) do
    local placeholder = '$' .. k .. '$'
    local result, i = {}, 1
    while true do
      local s, e = string.find(content, placeholder, i, true)
      if not s then table.insert(result, content:sub(i)); break end
      table.insert(result, content:sub(i, s - 1))
      table.insert(result, v)
      i = e + 1
    end
    content = table.concat(result)
  end
  -- Warn and remove any placeholders that had no matching variable.
  for key in content:gmatch('%$([%a_][%w_.]*)%$') do
    io.stderr:write(PREFIX .. ' warning: variable not found: "$' .. key ..
      '$" in "' .. template .. '"\n')
  end
  content = content:gsub('%$[%a_][%w_.]*%$', '')
  return content
end

--- Normalize a metadata value to a list of strings.
-- @param val  pandoc metadata value (List or scalar)
-- @return     table of strings
local function to_string_list(val)
  if not val then return {} end
  if pandoc.utils.type(val) == 'List' then
    return pandoc.List(val):map(pandoc.utils.stringify)
  end
  return { pandoc.utils.stringify(val) }
end

--- Build a list of RawBlocks from template paths.
-- @param list  pandoc metadata value (frontmatter or backmatter)
-- @param vars  table  flat substitution variables
-- @return      pandoc.Blocks
local function build_pages(list, vars)
  local blocks  = pandoc.Blocks({})
  local ext_str = EXTS[FORMAT]
  if not list then return blocks end
  for _, name in ipairs(to_string_list(list)) do
    if not ext_str then
      io.stderr:write(PREFIX .. ' warning: unsupported format "' .. FORMAT ..
        '", skipping "' .. name .. '"\n')
    else
      local path    = name .. '.' .. ext_str
      local content = load_template(path)
      if content then
        blocks:insert(pandoc.RawBlock(FORMAT, substitute(content, vars, path)))
      else
        io.stderr:write(PREFIX .. ' warning: template not found: "' .. path ..
          '" (searched: ' .. table.concat(PANDOC_STATE.resource_path, ', ') .. ')\n')
      end
    end
  end
  return blocks
end

function Pandoc(doc)
  local vars  = flatten_meta(doc.meta)
  local front = build_pages(doc.meta.frontmatter, vars)
  local back  = build_pages(doc.meta.backmatter,  vars)
  if #front > 0 then doc.blocks = front .. doc.blocks end
  if #back  > 0 then doc.blocks = doc.blocks .. back  end
  return doc
end
