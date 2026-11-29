-- Reads the content files of a bilingual chapter: finds the units and
-- the sync points inside them, checks that the two languages agree, and
-- lets TeX read one stretch of a content file under that file's own name
-- and line numbers, so that an error is reported where the text is.

local M = {}

local KINDS = { chapter = true, section = true, closing = true, unit = true }
local LISTS = { enumerate = true, itemize = true }
local CONTENT = "content"
local END = "\\izzunitend "

local problems = 0
local function problem(path, line, text)
  problems = problems + 1
  texio.write_nl("term and log", string.format("%s:%d: %s", path, line, text))
end

-- The line without its comment and the space around it.
local function strip(line)
  local text = line:gsub("\\\\", "  "):gsub("\\%%", "  "):gsub("%%.*", "")
  return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Divides the text of a unit into stretches, each to be set level with
-- its counterpart in the other language: once at every \sync, as
-- `marked`, and once at every paragraph and list item, as `paragraphs`.
-- A stretch runs from line `first` to line `last` and opens with an
-- item, with a paragraph to indent, or plain. A unit without text has
-- one stretch, whose `last` is before its `first`.
local function divide(unit, lines)
  local marked, paragraphs, syncs = {}, {}, {}
  local depth, environments = 0, {}
  local blank, begun, after_begin = false, false, false
  for n = unit.line, unit.last do
    local text = strip(lines[n])
    -- Only a list may run from one stretch into the next.
    local top = depth == 0
    for _, name in ipairs(environments) do
      top = top and LISTS[name] ~= nil
    end
    if text == "" then
      blank = blank or (top and lines[n]:find("^%s*$") ~= nil)
    elseif top and text == "\\sync" then
      syncs[#syncs + 1] = n
      begun, blank = false, true
    else
      local item = text:find("^\\item%f[%A]") ~= nil
      local list = LISTS[text:match("^\\begin%s*{([^}]*)}") or ""] ~= nil
      local opening = item and "item" or (blank and not list) and "indent"
        or "plain"
      if not begun then
        if #marked == 0 then
          opening = item and "item" or "plain"
        end
        marked[#marked + 1] = { first = n, last = n, opening = opening }
        paragraphs[#paragraphs + 1] =
          { first = n, last = n, opening = opening }
      else
        marked[#marked].last = n
        local closes = text:find("^\\end%s*{") ~= nil
        if top and not closes and not after_begin and (blank or item or list)
        then
          paragraphs[#paragraphs + 1] =
            { first = n, last = n, opening = opening }
        else
          paragraphs[#paragraphs].last = n
        end
      end
      begun, blank = true, false
      after_begin = list and text:find("^\\begin%s*%b{}%s*%b[]$") ~= nil
        or list and text:find("^\\begin%s*%b{}$") ~= nil
      for command, name in text:gmatch("\\(%a+)%s*{([^}]*)}") do
        if command == "begin" then
          environments[#environments + 1] = name
        elseif command == "end" and environments[#environments] == name then
          environments[#environments] = nil
        end
      end
      local braces = text:gsub("\\[{}]", "")
      depth = depth + select(2, braces:gsub("{", ""))
        - select(2, braces:gsub("}", ""))
    end
  end
  if #marked == 0 then
    marked[1] = { first = unit.line + 1, last = unit.line, opening = "plain" }
    paragraphs[1] = marked[1]
  end
  unit.first, unit.last = marked[1].first, marked[#marked].last
  unit.syncs, unit.marked, unit.paragraphs = syncs, marked, paragraphs
end

-- The kind of the marker that the text holds, if any.
local function marker(text)
  for kind in pairs(KINDS) do
    if text:find("\\" .. kind .. "%s*{") then
      return kind
    end
  end
end

local function read(language, name)
  local path = string.format("%s/%s/%s.tex", CONTENT, language, name)
  local file = { path = path, lines = {}, units = {}, by_id = {} }
  local handle = io.open(path, "rb")
  if not handle then
    problem(path, 1, "content file not found")
    return file
  end
  -- latexmk rebuilds when a file in the recorder's list changes.
  kpse.record_input_file(path)
  texio.write(" (" .. path .. ")")
  local unit
  for line in (handle:read("a") .. "\n"):gsub("\r\n", "\n"):gmatch("(.-)\n") do
    local n = #file.lines + 1
    local text = strip(line)
    local kind, id = text:match("^\\(%a+)%s*{([^{}]*)}$")
    if KINDS[kind] and line:sub(1, 1) == "\\" then
      unit = { kind = kind, id = id, line = n, last = n }
      file.units[#file.units + 1] = unit
      line = ""
    elseif marker(text) then
      problem(path, n, string.format(
        "\\%s must stand at the start of a line of its own", marker(text)))
    elseif unit then
      unit.last = n
    elseif text ~= "" then
      problem(path, n, "text before the first unit")
    end
    file.lines[n] = line
  end
  handle:close()
  for _, u in ipairs(file.units) do
    divide(u, file.lines)
  end
  return file
end

-- Where each ID was first defined, per language, across the whole book.
local seen = { en = {}, ar = {} }

local function register(language, file)
  for _, unit in ipairs(file.units) do
    local first = seen[language][unit.id]
    if first then
      problem(file.path, unit.line, string.format(
        "unit '%s' is defined twice (first at %s)", unit.id, first))
    else
      seen[language][unit.id] = string.format("%s:%d", file.path, unit.line)
      file.by_id[unit.id] = unit
    end
  end
end

local function pair(ar, en)
  for _, unit in ipairs(en.units) do
    if en.by_id[unit.id] == unit and not ar.by_id[unit.id] then
      problem(en.path, unit.line, string.format(
        "unit '%s' has no Arabic side; add it to %s", unit.id, ar.path))
    end
  end
  local units = {}
  for _, a in ipairs(ar.units) do
    local e = en.by_id[a.id]
    if ar.by_id[a.id] ~= a then
      -- a duplicate, already reported
    elseif not e then
      problem(ar.path, a.line, string.format(
        "unit '%s' has no English side; add it to %s", a.id, en.path))
    elseif e.kind ~= a.kind then
      problem(en.path, e.line, string.format(
        "unit '%s' is a \\%s here but a \\%s at %s:%d",
        a.id, e.kind, a.kind, ar.path, a.line))
    else
      -- The sides are set level at each \sync, or failing any, at each
      -- paragraph if they have as many.
      local by = "marked"
      if #a.syncs ~= #e.syncs then
        problem(en.path, e.syncs[1] or e.line, string.format(
          "unit '%s' has %d \\sync here but %d at %s:%d",
          a.id, #e.syncs, #a.syncs, ar.path, a.syncs[1] or a.line))
      elseif #a.syncs == 0 and #a.paragraphs == #e.paragraphs then
        by = "paragraphs"
      end
      units[#units + 1] = {
        id = a.id, kind = a.kind,
        en = { file = en, unit = e, stretches = e[by] },
        ar = { file = ar, unit = a, stretches = a[by] },
      }
    end
  end
  return units
end

local chapter = {}
local current

-- The place of a stretch, or without `s` of the unit.
local function where(language, u, s)
  local side = chapter[u][language]
  local part = s and side.stretches[s] or side.unit
  return side.file.path, math.min(part.first, part.last)
end

-- The kind of a unit; nothing past the last unit.
function M.kind(u)
  tex.sprint(-2, chapter[u] and chapter[u].kind or "")
end

-- The number of stretches in a unit.
function M.count(u)
  tex.sprint(#chapter[u].en.stretches)
end

function M.opening(language, u, s)
  tex.sprint(-2, chapter[u][language].stretches[s].opening)
end

-- Prints the title that a heading unit holds: its first paragraph.
function M.title(language, u)
  local side = chapter[u][language]
  local words = {}
  for n = side.unit.first, side.unit.last do
    local text = strip(side.file.lines[n])
    if text == "" then
      break
    end
    words[#words + 1] = text
  end
  tex.sprint(table.concat(words, " "))
end

-- Names the unit being set in every error message until M.leave().
function M.enter(language, u, s)
  local path, line = where(language, u, s)
  current = string.format("%s:%d: in unit '%s'", path, line, chapter[u].id)
end

function M.leave()
  current = nil
end

-- With this hook in place TeX leaves it to the hook to print where the
-- error is.
local function show_error()
  texio.write_nl("term and log", status.lasterrorcontext)
  if current then
    texio.write_nl("term and log", current)
  end
end

-- Reports a problem that TeX found in a stretch in the same form as the
-- ones found while parsing.
function M.report(language, u, s, text)
  local path, line = where(language, u, s)
  problem(path, line, string.format("unit '%s' %s", chapter[u].id, text))
end

-- While a chapter is being set: the stretch about to be read, whether
-- the file TeX has just opened is that stretch, and the same for every
-- file it has open.
local pending
local opened_stretch = false
local reading = {}

local function open_file(name)
  if pending then
    local lines, part, n = pending.lines, pending.part, 0
    pending = nil
    opened_stretch = true
    return {
      -- Every line outside the stretch reads as a comment, so TeX counts
      -- the lines of the real file. The stretch ends with a token that
      -- TeX refuses inside an argument, so an argument left open is
      -- reported at the last line of the stretch.
      reader = function()
        n = n + 1
        if n < part.first then
          return "%"
        elseif n < part.last then
          return lines[n]
        elseif n == part.last then
          return lines[n] .. (lines[n]:find("%%") and "" or END)
        elseif n == part.last + 1 and lines[part.last]:find("%%") then
          return END
        end
      end,
    }
  end
  local handle = io.open(name, "rb")
  return {
    reader = function()
      local line = handle:read("l")
      return line and line:gsub("\r$", "")
    end,
    close = function()
      handle:close()
    end,
  }
end

-- The content file is opened once for every stretch, so its name is
-- kept off the terminal and out of the log. TeX opens a file before it
-- announces it.
local function start_file(category, name)
  reading[#reading + 1] = opened_stretch
  if not opened_stretch then
    texio.write((category == 1 and " (" or " <") .. name)
  end
  opened_stretch = false
end

local function stop_file(category)
  if not table.remove(reading) then
    texio.write(category == 1 and ")" or ">")
  end
end

local callbacks = {
  open_read_file = open_file,
  start_file = start_file,
  stop_file = stop_file,
  show_error_hook = show_error,
}

-- Makes the next file TeX opens read as the stretch. Prints the path
-- to open, which is that of the content file.
function M.open(language, u, s)
  local side = chapter[u][language]
  pending = { lines = side.file.lines, part = side.stretches[s] }
  tex.sprint(-2, side.file.path)
end

-- Parses both files of a chapter and reports every problem found, each
-- as a line of the form file:line: message. Prints the number of units,
-- which are then known by their place in the Arabic file, or -1 if
-- there was a problem. M.unload() ends the chapter.
function M.load(name)
  local before = problems
  local files = {}
  for _, language in ipairs({ "en", "ar" }) do
    files[language] = read(language, name)
    register(language, files[language])
  end
  chapter = pair(files.ar, files.en)
  for name, callback in pairs(callbacks) do
    luatexbase.add_to_callback(name, callback, "izziyah")
  end
  tex.sprint(problems > before and -1 or #chapter)
end

-- Prints the height of the footnotes called from the given boxes.
function M.notes(...)
  local total = 0
  for _, box in ipairs({ ... }) do
    for note in node.traverse_id(node.id("ins"), tex.box[box].head) do
      total = total + note.height + note.depth
    end
  end
  tex.sprint(total .. "sp")
end

-- Removes from the given boxes what a side sets above its first line.
function M.behead(...)
  local above = {
    [node.id("rule")] = true, [node.id("penalty")] = true,
    [node.id("glue")] = true, [node.id("kern")] = true,
  }
  local lines = { [node.id("hlist")] = true, [node.id("vlist")] = true }
  for _, box in ipairs({ ... }) do
    local list = tex.box[box]
    local item = list.head
    while item and not lines[item.id] do
      local following = item.next
      if above[item.id] then
        list.head = node.remove(list.head, item)
        node.free(item)
      end
      item = following
    end
  end
end

-- Warns of a stretch taller than the page: its two sides then break
-- from page to page on their own and drift apart. `en`, `ar` and `page`
-- are heights in scaled points.
function M.measure(u, s, en, ar, page)
  if math.max(en, ar) > page then
    local path, line = where(en > ar and "en" or "ar", u, s)
    texio.write_nl("term and log", string.format(
      "%s:%d: warning: unit '%s' runs %.1f pages between sync points; "
        .. "split it or add \\sync",
      path, line, chapter[u].id, math.max(en, ar) / page))
  end
end

function M.unload()
  for name in pairs(callbacks) do
    luatexbase.remove_from_callback(name, "izziyah")
  end
end

return M
