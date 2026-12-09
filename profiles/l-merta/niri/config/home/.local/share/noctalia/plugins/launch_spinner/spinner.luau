--!nonstrict
-- "Opening Spotify…" with a spinner in the top bar while an app starts.
--
-- How it knows: when the dock, the launcher or a niri key starts an app, it
-- gives the app a one-time ticket (an XDG activation token). watcher.sh
-- spots new processes that carry one. The spinner stays until a window
-- opens whose process has that ticket (or descends from the app), until
-- every process with the ticket has quit, or for 20 seconds at most. If a
-- window can't be matched to its app, the next new window ends the oldest
-- launch.

local MAX_MS = 20000 -- give up after this, whatever happens
local SHOW_AFTER_MS = 350 -- an app that's already open just hands over and quits: don't blink
local SPIN_MS = 33 -- redraw rate while spinning (about 30 times a second)
local IDLE_MS = 60000
local WHITE = "#ffffff"

local pending = {} -- token -> { name, pids = { [pid]=true }, first, started }
local done = {} -- tokens already finished: their later child processes are ignored
local doneCount = 0
local ownToken = noctalia.getenv("XDG_ACTIVATION_TOKEN") or ""
local windows = nil -- window id -> { at, pid, app_id, title, claimed } (nil until the first snapshot)
local EARLY_WINDOW_MS = 3000
local claimEarlyWindows -- defined further down

-- Programs that only start the real app: look past them to what they run.
local WRAPPERS = { sh = true, bash = true, dash = true, zsh = true, env = true, exec = true,
  nohup = true, setsid = true, ["gtk-launch"] = true, ["uwsm-app"] = true, ["app2unit"] = true }

local function wrapper(word)
  return WRAPPERS[word] or string.find(word, "^python") ~= nil or string.find(word, "^electron") ~= nil
    or string.find(word, "^node") ~= nil or word == "java"
end

-- "/usr/lib/obsidian/app.asar" -> "obsidian", "/opt/x/steam.sh" -> "steam"
local function commandName(word)
  word = string.gsub(word, "^[\"']+", "")
  word = string.gsub(word, "[\"']+$", "")
  local dir, base = string.match(word, "^(.-)/?([^/]*)$")
  if base == "app.asar" or base == "resources" or base == "" then
    base = string.match(dir or "", "([^/]+)$") or base
  end
  base = string.gsub(base, "%.sh$", "")
  base = string.gsub(base, "%.AppImage$", "")
  return string.lower(base)
end

-- The real program in a command line (a list of words): skips shells,
-- env, VAR=value, options, and looks inside `sh -c "..."`.
local function realCommand(words, depth)
  depth = depth or 0
  local i = 1
  while i <= #words do
    local w = words[i]
    local name = commandName(w)
    if w == "-c" and words[i + 1] ~= nil and depth < 3 then
      local inner = {}
      for word in string.gmatch(words[i + 1], "%S+") do
        inner[#inner + 1] = word
      end
      return realCommand(inner, depth + 1)
    elseif string.sub(w, 1, 1) == "-" or string.find(w, "^[%a_][%w_]*=") or name == "" or wrapper(name) then
      i = i + 1
    else
      return name
    end
  end
  return nil
end

-- App names: the .desktop entries, looked up by the command they run.
local names = {} -- lowercase command or id -> display name
local LIST_APPS = [[
dirs="${XDG_DATA_HOME:-$HOME/.local/share}:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
IFS=:
for d in $dirs; do
  [ -d "$d/applications" ] && find -L "$d/applications" -name '*.desktop' -type f 2>/dev/null
done | while IFS= read -r f; do
  awk -v id="$(basename "$f" .desktop)" '
    /^\[/ { sect = ($0 == "[Desktop Entry]"); next }
    sect && /^Name=/ && name == "" { name = substr($0, 6) }
    sect && /^Exec=/ && exec == "" { exec = substr($0, 6) }
    sect && /^(NoDisplay|Hidden)=true/ { hide = 1 }
    END { if (name != "") print id "\t" name "\t" exec "\t" hide }' "$f"
done
]]

-- Several entries can run the same program (kitty.desktop and the hidden
-- kitty-open.desktop): a visible one beats a hidden one, and one whose file
-- is named after the program beats the rest.
local rank = {}
local function remember(key, name, r)
  key = string.lower(key or "")
  if key ~= "" and (names[key] == nil or r > rank[key]) then
    names[key] = name
    rank[key] = r
  end
end

noctalia.runAsync({ "sh", "-c", LIST_APPS }, function(result)
  for line in string.gmatch((result.stdout or "") .. "\n", "([^\n]*)\n") do
    local id, name, exec, hide = string.match(line, "^([^\t]*)\t([^\t]*)\t(.*)\t([01]?)$")
    if id ~= nil then
      -- the program Exec really runs (past sh -c, env, ...)
      local words = {}
      local rest = exec
      -- keep a quoted sh -c argument together
      local before, quoted = string.match(exec, "^(.-%-c)%s+'(.*)'")
      if before ~= nil then
        for word in string.gmatch(before, "%S+") do
          words[#words + 1] = word
        end
        words[#words + 1] = quoted
      else
        for word in string.gmatch(rest, "%S+") do
          words[#words + 1] = word
        end
      end
      local cmd = realCommand(words)
      local shown = hide ~= "1" and 2 or 0
      local short = string.lower(string.match(id, "([^%.]+)$") or id) -- org.gnome.Nautilus -> nautilus
      if cmd ~= nil then
        remember(cmd, name, shown + ((cmd == string.lower(id) or cmd == short) and 1 or 0))
      end
      remember(id, name, shown + 1)
      remember(short, name, shown + 1)
    end
  end
end)

local function prettyName(cmd)
  local n = names[cmd]
  if n ~= nil then
    return n
  end
  return (string.gsub(cmd, "^%l", string.upper))
end

-- The app's name: the earliest process of this launch whose program is a
-- known app (so a helper like tar or zenity that starts later doesn't
-- rename it), otherwise the earliest process's program.
local function pickName(p)
  local bestKnown, bestAny = nil, nil
  for pid, cmd in pairs(p.cmds) do
    if names[cmd] ~= nil and (bestKnown == nil or pid < bestKnown) then
      bestKnown = pid
    end
    if bestAny == nil or pid < bestAny then
      bestAny = pid
    end
  end
  local pid = bestKnown or bestAny
  if pid == nil then
    return nil
  end
  return prettyName(p.cmds[pid])
end

local function finish(token)
  if pending[token] ~= nil then
    pending[token] = nil
  end
  if not done[token] then
    done[token] = true
    doneCount = doneCount + 1
    if doneCount > 500 then -- keep the list from growing for ever
      done, doneCount = { [token] = true }, 1
    end
  end
  update()
end

local function anyPending()
  return next(pending) ~= nil
end

-- Processes whose parent has the same ticket: either the inside of a launch
-- that's being tracked, or just a command run later inside an app that was
-- started long ago (every command in a terminal from the dock has its
-- ticket). Kept for a moment in case their launch shows up right after.
local children = {} -- token -> { at, lines = { {pid, words} } }

local function addProcess(p, pid, words)
  p.pids[pid] = true
  local cmd = realCommand(words)
  if cmd ~= nil then
    p.cmds[pid] = cmd
  end
end

-- A new process with a ticket.
local function onLine(line)
  local token, pid, _ppid, same, argv = string.match(line, "^([^\t]+)\t(%d+)\t(%d*)\t([01])\t(.*)$")
  if token == nil or token == ownToken or done[token] then
    return
  end
  pid = tonumber(pid)
  local words = {}
  for word in string.gmatch(argv, "([^\31]+)") do
    words[#words + 1] = word
  end
  local p = pending[token]
  if p == nil then
    if same == "1" then
      -- Only a process started straight by the dock, launcher or niri
      -- (its parent has no such ticket) starts a launch.
      local c = children[token] or { at = noctalia.nowMs(), lines = {} }
      c.lines[#c.lines + 1] = { pid, words }
      children[token] = c
      return
    end
    p = { pids = {}, cmds = {}, started = noctalia.nowMs() }
    pending[token] = p
    local c = children[token]
    if c ~= nil then
      for _, l in ipairs(c.lines) do
        addProcess(p, l[1], l[2])
      end
      children[token] = nil
    end
  end
  addProcess(p, pid, words)
  p.name = pickName(p)
  claimEarlyWindows()
  update()
end

noctalia.runStream("exec bash " .. noctalia.expandPath("~/.local/share/noctalia/plugins/launch_spinner/watcher.sh"),
  function(line)
    local ok, err = pcall(onLine, line)
    if not ok then
      noctalia.log("launch_spinner: " .. tostring(err))
    end
  end)

-- /proc/<pid>/stat -> parent pid
local function parentOf(pid)
  local stat = noctalia.readFile("/proc/" .. tostring(pid) .. "/stat")
  if stat == nil then
    return nil
  end
  return tonumber(string.match(stat, "%) %S+ (%d+)"))
end

-- Which waiting app does this window belong to?
local function ownerOf(pid)
  if pid == nil then
    return nil
  end
  local env = noctalia.readFile("/proc/" .. tostring(pid) .. "/environ")
  if env ~= nil then
    local token = string.match(env, "XDG_ACTIVATION_TOKEN=([^%z]+)")
    if token ~= nil and pending[token] ~= nil then
      return token
    end
  end
  local p = pid
  for _ = 1, 16 do
    for token, info in pairs(pending) do
      if info.pids[p] then
        return token
      end
    end
    p = parentOf(p)
    if p == nil or p <= 1 then
      break
    end
  end
  return nil
end

-- A window, matched to a pending launch: by process (Wayland apps), then by
-- name (X11 apps through xwayland-satellite report the satellite's pid).
local function matchWindow(w)
  local ok, token = pcall(ownerOf, w.pid)
  if ok and token ~= nil then
    return token
  end
  local id = string.lower((w.app_id or "") .. " " .. (w.title or ""))
  for t, info in pairs(pending) do
    local name = string.lower(info.name or "")
    if name ~= "" and string.find(id, name, 1, true) then
      return t
    end
    for _, cmd in pairs(info.cmds) do
      if #cmd > 2 and string.find(id, cmd, 1, true) then
        return t
      end
    end
  end
  return nil
end

local function newWindow(w)
  local rec = { at = noctalia.nowMs(), pid = w.pid, app_id = w.app_id, title = w.title, claimed = false }
  windows[w.id] = rec
  local token = matchWindow(w)
  noctalia.log("launch_spinner: window " .. tostring(w.app_id) .. " pid " .. tostring(w.pid)
    .. " -> " .. tostring(token))
  if token == nil then
    -- Can't tell whose window it is (sandboxed apps, odd launchers):
    -- a new window right after a launch is almost surely that app.
    local oldest = nil
    for t, info in pairs(pending) do
      if oldest == nil or info.started < pending[oldest].started then
        oldest = t
      end
    end
    token = oldest
  end
  if token ~= nil then
    rec.claimed = true
    finish(token)
  end
end

-- Chromium apps (Spotify, Vesktop, Brave) wipe the ticket from their main
-- process right away, so a launch can be noticed only after its window is
-- already up (from a helper process that kept the ticket). Look back at
-- windows that opened in the last few seconds and nobody claimed.
claimEarlyWindows = function()
  if windows == nil then
    return
  end
  local now = noctalia.nowMs()
  for _, rec in pairs(windows) do
    if not rec.claimed and rec.at > 0 and now - rec.at < EARLY_WINDOW_MS then
      local token = matchWindow(rec)
      if token ~= nil then
        rec.claimed = true
        noctalia.log("launch_spinner: early window " .. tostring(rec.app_id) .. " -> " .. tostring(token))
        finish(token)
      end
    end
  end
end

noctalia.compositor.subscribe({ events = { "windows" } }, function(event, data)
  if event == "WindowsChanged" then
    local first = windows == nil
    local old = windows or {}
    windows = {}
    for _, w in ipairs(data.windows or {}) do
      if first then
        windows[w.id] = { at = 0, pid = w.pid, app_id = w.app_id, title = w.title, claimed = true }
      elseif old[w.id] ~= nil then
        windows[w.id] = old[w.id]
      else
        -- opened while the event stream was reconnecting
        newWindow(w)
      end
    end
  elseif event == "WindowOpenedOrChanged" and data.window ~= nil then
    local w = data.window
    windows = windows or {}
    local rec = windows[w.id]
    if rec == nil then
      newWindow(w)
    else
      rec.app_id, rec.title = w.app_id, w.title
    end
  elseif event == "WindowClosed" and windows ~= nil then
    windows[data.id] = nil
  end
  -- ("reset": keep the list, so the snapshot after reconnecting is compared
  -- with it and windows opened in between still count)
end)


local function render()
  local newest = nil
  local count = 0
  local now = noctalia.nowMs()
  for _, info in pairs(pending) do
    if now - info.started < SHOW_AFTER_MS then
      continue
    end
    count = count + 1
    if newest == nil or info.started > newest.started then
      newest = info
    end
  end
  if newest == nil then
    barWidget.setVisible(false)
    return
  end
  barWidget.setVisible(true)
  local text = "Opening " .. (newest.name or "app")
  if count > 1 then
    text = text .. "  +" .. tostring(count - 1)
  end
  local angle = (noctalia.nowMs() % 900) / 900 * 360
  local container = barWidget.isVertical() and ui.column or ui.row
  barWidget.render(container({ gap = 7, align = "center" }, {
    ui.glyph({ name = "loader-2", size = 15, color = WHITE, rotation = angle }),
    ui.label({ text = text, color = WHITE, fontWeight = "bold", maxWidth = 260, maxLines = 1 }),
  }))
end

local function step()
  local now = noctalia.nowMs()
  for token, c in pairs(children) do
    if now - c.at > 2000 then
      children[token] = nil
      done[token] = true -- an old app's ticket: ignore it from now on
    end
  end
  for token, info in pairs(pending) do
    local alive = false
    for pid in pairs(info.pids) do
      if noctalia.fileExists("/proc/" .. tostring(pid)) then
        alive = true
      else
        info.pids[pid] = nil
      end
    end
    -- Quit without a window (or handed over to a copy that was already
    -- open), or it's just taking too long: stop spinning.
    if (not alive and now - info.started > 400) or now - info.started > MAX_MS then
      pending[token] = nil
      done[token] = true
    end
  end
  noctalia.setUpdateInterval((anyPending() or next(children) ~= nil) and SPIN_MS or IDLE_MS)
  render()
end

function update()
  local ok, err = pcall(step)
  if not ok then
    -- Never leave a frozen "Opening …" behind.
    pending = {}
    barWidget.setVisible(false)
    noctalia.log("launch_spinner: " .. tostring(err))
  end
end
