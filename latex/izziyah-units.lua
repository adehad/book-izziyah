-- Reads the content files of a bilingual chapter: finds the units,
-- checks that the two languages agree, and lets TeX read one unit of a
-- content file under that file's own name and line numbers, so that an
-- error is reported where the text is.

local M = {}

local KINDS = { chapter = true, section = true, closing = true, unit = true }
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

-- `first` and `last` are the first and last lines of the unit that hold
-- text; a unit without text has `last` before `first`.
local function measure(unit, lines)
  local first, last
  for n = unit.line, unit.last do
    if strip(lines[n]) ~= "" then
      first = first or n
      last = n
    end
  end
  unit.first = first or unit.line + 1
  unit.last = last or unit.line
  unit.item = first ~= nil and strip(lines[first]):find("^\\item%f[%A]") ~= nil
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
    measure(u, file.lines)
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
      units[#units + 1] = {
        id = a.id, kind = a.kind,
        en = { file = en, unit = e },
        ar = { file = ar, unit = a },
      }
    end
  end
  return units
end

local chapter = {}
local current

local function where(language, u)
  local side = chapter[u][language]
  return side.file.path, math.min(side.unit.first, side.unit.last)
end

function M.kind(u)
  tex.sprint(-2, chapter[u].kind)
end

function M.opens_with_item(language, u)
  tex.sprint(chapter[u][language].unit.item and 1 or 0)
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
function M.enter(language, u)
  local path, line = where(language, u)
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

-- Reports a problem that TeX found in a unit in the same form as the
-- ones found while parsing.
function M.report(language, u, text)
  local path, line = where(language, u)
  problem(path, line, string.format("unit '%s' %s", chapter[u].id, text))
end

-- While a chapter is being set: the unit about to be read, whether the
-- file TeX has just opened is that unit, and the same for every file it
-- has open.
local pending
local opened_unit = false
local reading = {}

local function open_file(name)
  if pending then
    local lines, unit, n = pending.file.lines, pending.unit, 0
    pending = nil
    opened_unit = true
    return {
      -- Every line outside the unit reads as a comment, so TeX counts
      -- the lines of the real file. The unit ends with a token that TeX
      -- refuses inside an argument, so an argument left open is reported
      -- at the last line of the unit.
      reader = function()
        n = n + 1
        if n < unit.first then
          return "%"
        elseif n < unit.last then
          return lines[n]
        elseif n == unit.last then
          return lines[n] .. (lines[n]:find("%%") and "" or END)
        elseif n == unit.last + 1 and lines[unit.last]:find("%%") then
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

-- A unit is read from its content file once per unit, so the name of
-- that file is kept off the terminal and out of the log. TeX opens a
-- file before it announces it.
local function start_file(category, name)
  reading[#reading + 1] = opened_unit
  if not opened_unit then
    texio.write((category == 1 and " (" or " <") .. name)
  end
  opened_unit = false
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

-- Makes the next file TeX opens read as the unit. Prints the path to
-- open, which is that of the content file.
function M.open(language, u)
  pending = chapter[u][language]
  tex.sprint(-2, pending.file.path)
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

function M.unload()
  for name in pairs(callbacks) do
    luatexbase.remove_from_callback(name, "izziyah")
  end
end

return M
