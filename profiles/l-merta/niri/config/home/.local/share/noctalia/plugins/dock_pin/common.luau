--!nonstrict
-- Shared by the two launcher entries of "Pin to dock" (pin.luau, dock.luau):
-- reading the installed apps, the dock's pinned list, and pinning.

-- Rows from this provider sit just under the app they belong to: Noctalia
-- scores an app whose name matches as fuzzy * 5 (+ 500 when the name starts
-- with what you typed) + 3000, so this mirrors that and takes a hair less.
local NAME_PRIORITY = 3000
local STARTS_BONUS = 500

local apps = {} -- { id, name, icon, wmclass }
local appsAt = -1e12 -- when the app list was read
local loading = false

-- Read every visible app's .desktop file: id, Name, Icon, StartupWMClass.
-- Your own ~/.local/share/applications comes first and wins (that's also
-- where the profile hides apps you don't use).
local LIST_APPS = [[
dirs="${XDG_DATA_HOME:-$HOME/.local/share}:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
IFS=:
for d in $dirs; do
  [ -d "$d/applications" ] || continue
  find -L "$d/applications" -name '*.desktop' -type f 2>/dev/null | while IFS= read -r f; do
    rel=${f#"$d/applications/"}
    printf '%s\t%s\n' "$(printf '%s' "${rel%.desktop}" | tr / -)" "$f"
  done
done | awk -F '\t' '
  !seen[$1]++ {
    id = $1; file = $2; sect = 0; name = ""; icon = ""; wm = ""; type = ""; hide = 0
    while ((getline line < file) > 0) {
      if (line ~ /^\[/) { sect = (line == "[Desktop Entry]"); continue }
      if (!sect) continue
      if (line ~ /^Name=/ && name == "") name = substr(line, 6)
      else if (line ~ /^Icon=/) icon = substr(line, 6)
      else if (line ~ /^StartupWMClass=/) wm = substr(line, 16)
      else if (line ~ /^Type=/) type = substr(line, 6)
      else if (line ~ /^(NoDisplay|Hidden)=true/) hide = 1
    }
    close(file)
    if (!hide && type == "Application" && name != "") print id "\t" name "\t" icon "\t" wm
  }'
]]

local function lower(s)
  return string.lower(s or "")
end

local function stem(entry)
  -- dock entries may be ids, WM classes, names or .desktop paths
  local s = lower(entry)
  s = string.gsub(s, "^.*/", "")
  s = string.gsub(s, "%.desktop$", "")
  return s
end

local function pinnedList()
  local list = noctalia.getSetting("dock.pinned")
  if type(list) ~= "table" then
    return {}
  end
  return list
end

-- Same matching the dock uses: id, then WM class, then name.
local function matches(entry, app)
  local s = stem(entry)
  return s == lower(app.id) or (app.wmclass ~= "" and s == lower(app.wmclass)) or s == lower(app.name)
end

local function isPinned(app, list)
  for _, entry in ipairs(list) do
    if matches(entry, app) then
      return true
    end
  end
  return false
end

local function tomlList(list)
  local parts = {}
  for _, v in ipairs(list) do
    parts[#parts + 1] = noctalia.json.encode(tostring(v)) -- a JSON string is a valid TOML string
  end
  return "[" .. table.concat(parts, ", ") .. "]"
end

local function loadApps(after)
  if loading then
    return
  end
  loading = true
  noctalia.runAsync({ "sh", "-c", LIST_APPS }, function(result)
    loading = false
    local list = {}
    for line in string.gmatch((result.stdout or "") .. "\n", "([^\n]*)\n") do
      local id, name, icon, wm = string.match(line, "^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)$")
      if id ~= nil then
        list[#list + 1] = { id = id, name = name, icon = icon, wmclass = wm }
      end
    end
    table.sort(list, function(a, b)
      return lower(a.name) < lower(b.name)
    end)
    apps = list
    appsAt = noctalia.nowMs()
    if after ~= nil then
      after()
    end
  end)
end

local function nameScore(text, app)
  local s = noctalia.fuzzyScore(text, lower(app.name))
  if s == nil then
    return nil
  end
  s = s * 5
  if string.sub(lower(app.name), 1, #text) == lower(text) then
    s = s + STARTS_BONUS
  end
  return s
end

local function row(app, pinned, score, short)
  return {
    id = app.id,
    title = pinned and ("Unpin " .. app.name .. " from dock") or ("Pin " .. app.name .. " to dock"),
    subtitle = short and (pinned and "On the dock now. Enter removes it" or "Enter adds it to the dock")
      or (pinned and "Pinned. Enter unpins it" or "Not pinned. Enter pins it"),
    icon = app.icon ~= "" and app.icon or nil,
    glyph = pinned and "pinned-off" or "pin",
    score = score,
  }
end


local M = {}

-- Calls `answer()` now with what is known, and again once a fresh app list
-- is read (at most once a minute, so new installs show up).
function M.query(text, answer)
  answer()
  if noctalia.nowMs() - appsAt > 60000 then
    loadApps(function()
      answer()
    end)
  end
end

function M.apps()
  return apps
end

M.pinnedList = pinnedList
M.isPinned = isPinned
M.nameScore = nameScore
M.row = row
M.NAME_PRIORITY = NAME_PRIORITY

function M.toggle(id)
  local list = pinnedList()
  local app = nil
  for _, a in ipairs(apps) do
    if a.id == id then
      app = a
      break
    end
  end
  if app == nil then
    return
  end
  local new = {}
  local was = false
  for _, entry in ipairs(list) do
    if matches(entry, app) then
      was = true
    else
      new[#new + 1] = entry
    end
  end
  if not was then
    new[#new + 1] = app.id
  end
  -- The same place the dock's own right-click "Pin" saves to. Saving it
  -- reloads this plugin (it reads dock.pinned), so a callback here would
  -- never run: the confirmation goes in the same shell command instead.
  local note = noctalia.json.encode({
    app_name = "Dock",
    summary = app.name,
    body = was and "Removed from the dock" or "Pinned to the dock",
    -- (notifications take a glyph or a file path, not a theme icon name)
    icon = was and "pinned-off" or "pin",
  })
  noctalia.runAsync({ "sh", "-c",
    'out=$(noctalia msg config-set dock.pinned "$1" 2>&1); case "$out" in error*) noctalia msg notification-show "Pin to dock" "Couldn\'t change the dock: $out" ;; *) noctalia msg notification-show "$2" ;; esac',
    "sh", tomlList(new), note })
end

return M
