--!nonstrict
-- The song that's playing, as one card:
--   [cover]  Title
--            Artist
--            Spotify
--            1:23 ━━━━━━━━━━━━━━━━━━  3:45     [play/pause]
-- Hidden when nothing plays. Covers from the web are saved to
-- ~/.cache/rice/covers/ first (Noctalia only shows local images).

local WIDTH = 420
local HEIGHT = 124
local COVER = 96

local visible = nil
local coverFor = "" -- artUrl the current cover belongs to
local coverPath = nil -- local file, once it is there
local pending = {} -- artUrls being fetched

local function fmt(ms)
  if ms == nil or ms <= 0 then
    return "0:00"
  end
  local s = math.floor(ms / 1000)
  return string.format("%d:%02d", s // 60, s % 60)
end

-- "org.mpris.MediaPlayer2.spotify.instance123" -> "spotify"
local function playerName(busName)
  local name = string.gsub(busName or "", "^org%.mpris%.MediaPlayer2%.", "")
  return name
end

local function cacheName(url)
  -- Hash only the ends and the length: a data: URL can be hundreds of KB,
  -- and hashing all of it runs over Noctalia's per-call CPU budget.
  local key = #url .. ":" .. string.sub(url, 1, 128) .. string.sub(url, -128)
  local h = 5381
  for i = 1, #key do
    h = (h * 33 + string.byte(key, i)) % 4294967296
  end
  return noctalia.expandPath("~/.cache/rice/covers/" .. string.format("%08x", h))
end

-- Make sure the cover for this artUrl is a local file; render again when it is.
local function fetchCover(url, player)
  if url == coverFor then
    return
  end
  coverFor = url
  coverPath = nil
  if url == "" then
    return
  end
  if string.sub(url, 1, 7) == "file://" then
    local path = string.gsub(string.sub(url, 8), "%%(%x%x)", function(hex)
      return string.char(tonumber(hex, 16))
    end)
    coverPath = path
    return
  end
  local dest = cacheName(url)
  if noctalia.fileExists(dest) then
    coverPath = dest
    return
  end
  if pending[url] then
    return
  end
  pending[url] = true
  local function done(ok)
    pending[url] = nil
    if ok and coverFor == url then
      coverPath = dest
      update()
    end
  end
  if string.sub(url, 1, 5) == "data:" then
    -- data:image/png;base64,....  Too big to pass as an argument (Linux caps
    -- one at 128 KB), so ask playerctl for it again inside the shell and
    -- decode it there.
    noctalia.runAsync({ "sh", "-c", 'mkdir -p "$(dirname "$1")" && playerctl --player="$2" metadata mpris:artUrl | sed "s/^data:[^,]*,//" | base64 -d > "$1.part" && mv "$1.part" "$1"', "sh", dest, player },
      function(result)
        done(result.exitCode == 0)
      end)
  else
    noctalia.runAsync({ "mkdir", "-p", noctalia.expandPath("~/.cache/rice/covers") }, function()
      noctalia.download(url, dest, done)
    end)
  end
end

function onToggle()
  local player = noctalia.mediaPlayer()
  if player == nil then
    return
  end
  noctalia.runAsync({ "playerctl", "--player=" .. playerName(player.busName), "play-pause" })
  -- The new state arrives with the next tick.
end

local function render(player)
  local artists = table.concat(player.artists or {}, ", ")
  local source = player.identity ~= "" and player.identity or playerName(player.busName)
  local playing = player.status == "Playing"
  local length = player.lengthMs or 0
  local position = math.min(player.positionMs or 0, length > 0 and length or math.huge)

  local cover
  if coverPath ~= nil then
    cover = ui.image({ path = coverPath, width = COVER, height = COVER, radius = 12, fit = "cover" })
  else
    cover = ui.box({ width = COVER, height = COVER, radius = 12, fill = "surface_container/0.6" })
  end

  local textWidth = WIDTH - COVER - 28 - 14 - 56
  local info = ui.column({ gap = 2, flexGrow = 1, justify = "center" }, {
    ui.label({ text = player.title ~= "" and player.title or "Unknown title", fontSize = 17, fontWeight = "bold",
      color = "on_surface", maxWidth = textWidth, maxLines = 1, shadow = true }),
    ui.label({ text = artists ~= "" and artists or " ", fontSize = 14, color = "on_surface/0.85",
      maxWidth = textWidth, maxLines = 1, shadow = true }),
    ui.label({ text = source, fontSize = 12, fontWeight = "bold", color = "primary", maxWidth = textWidth, maxLines = 1 }),
    ui.row({ gap = 8, align = "center" }, {
      ui.label({ text = fmt(position), fontSize = 11, color = "on_surface/0.8" }),
      ui.progress({ progress = length > 0 and position / length or 0, fill = "primary", track = "on_surface/0.2",
        radius = 2, height = 4, flexGrow = 1 }),
      ui.label({ text = length > 0 and fmt(length) or "--:--", fontSize = 11, color = "on_surface/0.8" }),
    }),
  })

  desktopWidget.render(ui.row({
    width = WIDTH, height = HEIGHT, gap = 14, padding = 14, align = "center",
    fill = "surface/0.55", radius = 20,
  }, {
    cover,
    info,
    ui.button({ glyph = playing and "media-pause" or "media-play", variant = "primary", controlSize = "lg",
      width = 44, height = 44, onClick = "onToggle" }),
  }))
end

function update()
  desktopWidget.setWantsSecondTicks(true)
  local player = noctalia.mediaPlayer()
  local show = player ~= nil and player.status ~= "Stopped" and (player.title ~= "" or player.artUrl ~= "")
  if show ~= visible then
    visible = show
    desktopWidget.setVisible(show)
  end
  if not show then
    return
  end
  fetchCover(player.artUrl or "", playerName(player.busName))
  render(player)
end
