--- history.lua — Append-only record of every AI answer, one JSON object per line
--
-- Meant for later analysis (which model does what well, what the user keeps
-- asking to have fixed), so each line stands on its own: a JSON Lines file can
-- be read by anything, appended to without parsing, and survives a torn last
-- line.  Writing is synchronous but tiny, and failures only ever reach the
-- console — recording must never get in the way of the answer itself.

---@diagnostic disable-next-line: undefined-global
local hs = hs

local log = hs.logger.new("AgentMenu.history", "info")

local M = {}

---@type string|nil
local path = nil   -- nil = recording disabled

--- Create `dir` and any missing parents.
local function mkdirs(dir)
  if hs.fs.attributes(dir, "mode") == "directory" then return true end
  local parent = dir:match("^(.*)/[^/]+$")
  if parent and parent ~= "" and not mkdirs(parent) then return false end
  return hs.fs.mkdir(dir) or hs.fs.attributes(dir, "mode") == "directory"
end

--- Set the history file.  nil disables recording.
--@param p string|nil  Absolute path (already ~-expanded by config.lua)
function M.setPath(p)
  path = p
  if not path then return end
  local dir = path:match("^(.*)/[^/]+$")
  if dir and not mkdirs(dir) then
    log.w("cannot create directory for history file: " .. dir)
  end
end

--- ISO 8601 local time with a colon in the offset, e.g. 2026-10-08T14:03:12+09:00
local function timestamp()
  local s = os.date("%Y-%m-%dT%H:%M:%S%z")
  return (tostring(s):gsub("([+-]%d%d)(%d%d)$", "%1:%2"))
end

--- Append one entry.  `ts` is filled in here.
--@param entry table  Plain values only (strings, numbers, booleans, tables)
function M.record(entry)
  if not path then return end
  entry.ts = timestamp()
  local ok, line = pcall(hs.json.encode, entry)
  if not ok or type(line) ~= "string" then
    log.w("cannot encode history entry: " .. tostring(line))
    return
  end
  local f, openErr = io.open(path, "a")
  if not f then
    log.w("cannot open history file: " .. tostring(openErr))
    return
  end
  f:write(line, "\n")
  f:close()
end

return M
