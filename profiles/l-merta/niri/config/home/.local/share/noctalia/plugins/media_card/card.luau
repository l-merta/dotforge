--!nonstrict
-- The song that's playing, on the lock screen, in three looks:
--   small:   [cover] Title / Artist, a time bar, prev / play / next, lyrics
--   big:     tap the cover: a big cover with the controls under it
--   lyrics:  tap the lyrics button: the words next to the big cover, the
--            line being sung bright, the rest faded
-- Works with any player that shows up in the bar (MPRIS). Lyrics come from
-- lrclib.net (free, no account), looked up by artist + title, so they work
-- for Spotify, YouTube in the browser, local files and so on.
-- It also draws your round avatar (~/.cache/rice/avatar-round.png, made by
-- rice-lockscreen-setup) above the card, so the lock screen reads: time,
-- avatar, song, password. When you open the song (big cover or lyrics) the
-- avatar shrinks and fades away; with nothing playing only the avatar shows.
-- Covers are saved to ~/.cache/rice/covers/ first (Noctalia only shows
-- local images).

-- The widget's box on the lock screen (rice-lockscreen-setup must match).
local BOX_W = 820
local BOX_H = 680

-- The avatar now sits under the clock as its own lock screen widget, so the
-- card doesn't draw it (set this to 120 to draw it above the card again).
local AVATAR = 0
local AVATAR_GAP = 28
local FADE_MS = 320

local SMALL_W = 400
local SMALL_COVER = 64
local BIG_COVER = 260
local BIG_W = 260
local LYRICS_W = 420
local LYRICS_LINES = 7

-- Moving between the looks: the old look fades and sinks a little, then the
-- new one rises and fades in. Between the big cover and lyrics the cover
-- slides sideways and the words fade in next to it instead.
local ANIM_MS = 420
local OUT_PART = 0.38 -- share of ANIM_MS spent fading the old look out
local LYRICS_SHIFT = (BIG_W + 40 + LYRICS_W) / 2 - BIG_W / 2 -- cover's slide
local LINE_MS = 360 -- lyrics gliding up when the next line starts
local LINE_STEP = 41 -- one lyrics line plus the gap, in px

local CARD_FILL = "surface/0.45"
local CARD_BORDER = "on_surface/0.12"

local big = false
local hidden = 0.0 -- 0 = avatar shown, 1 = avatar gone
local fadeFrom, fadeTo, fadeStart = 0.0, 0.0, 0
local showLyrics = false

-- Which look is on screen and where the animation between looks is.
-- Looks: "none" (nothing playing), "small", "big", "lyrics".
local fromLook, toLook, lookStart = "none", "none", 0
local lyricsFirst, lineStart = 0, 0 -- first lyrics line shown, when it moved

local coverFor = "" -- artUrl the current cover belongs to
local coverPath = nil -- local file, once it is there
local pending = {} -- artUrls being fetched

local lyricsFor = "" -- "artist\ntitle" the lyrics belong to
local lyrics = nil -- { synced = bool, lines = { { ms, text } } } or {} when none
local lyricsBusy = false

local function fmt(ms)
  if ms == nil or ms <= 0 then
    return "0:00"
  end
  local s = math.floor(ms / 1000)
  return string.format("%d:%02d", s // 60, s % 60)
end

-- "org.mpris.MediaPlayer2.spotify.instance123" -> "spotify.instance123"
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
    coverPath = noctalia.string.urlDecode(string.sub(url, 8))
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
    -- Too big to pass as an argument (Linux caps one at 128 KB), so ask
    -- playerctl for it again inside the shell and decode it there.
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

-- "[01:23.45] words" lines -> { {83450, "words"}, ... }
local function parseSynced(text)
  local lines = {}
  for line in string.gmatch(text .. "\n", "([^\n]*)\n") do
    local m, s, rest = string.match(line, "^%[(%d+):(%d+%.?%d*)%]%s*(.*)$")
    if m ~= nil then
      lines[#lines + 1] = { math.floor((tonumber(m) * 60 + tonumber(s)) * 1000), rest }
    end
  end
  return lines
end

local function parsePlain(text)
  local lines = {}
  for line in string.gmatch(text .. "\n", "([^\n]*)\n") do
    if line ~= "" then
      lines[#lines + 1] = { -1, line }
    end
  end
  return lines
end

-- Look the song up on lrclib.net once per song.
local function fetchLyrics(player, artists)
  local key = artists .. "\n" .. (player.title or "")
  if key == lyricsFor or lyricsBusy then
    return
  end
  lyricsFor = key
  lyrics = nil
  if (player.title or "") == "" then
    lyrics = { synced = false, lines = {} }
    return
  end
  lyricsBusy = true
  local enc = noctalia.string.urlEncode
  local url = "https://lrclib.net/api/get?artist_name=" .. enc(artists) .. "&track_name=" .. enc(player.title)
  if (player.album or "") ~= "" then
    url = url .. "&album_name=" .. enc(player.album)
  end
  if (player.lengthMs or 0) > 0 then
    url = url .. "&duration=" .. tostring(math.floor(player.lengthMs / 1000 + 0.5))
  end
  local function finish(found)
    lyricsBusy = false
    if lyricsFor == key then
      lyrics = found or { synced = false, lines = {} }
      update()
    end
  end
  local function parse(res)
    if res == nil or not res.ok or res.body == nil then
      return nil
    end
    local okDecode, obj = pcall(noctalia.json.decode, res.body)
    if not okDecode or type(obj) ~= "table" then
      return nil
    end
    if type(obj.syncedLyrics) == "string" and obj.syncedLyrics ~= "" then
      return { synced = true, lines = parseSynced(obj.syncedLyrics) }
    end
    if type(obj.plainLyrics) == "string" and obj.plainLyrics ~= "" then
      return { synced = false, lines = parsePlain(obj.plainLyrics) }
    end
    return nil
  end
  noctalia.http({ url = url, method = "GET" }, function(res)
    local found = parse(res)
    if found ~= nil then
      finish(found)
      return
    end
    -- No exact match (album or length differ): try a looser search.
    local search = "https://lrclib.net/api/search?artist_name=" .. enc(artists) .. "&track_name=" .. enc(player.title)
    noctalia.http({ url = search, method = "GET" }, function(res2)
      local result = nil
      if res2 ~= nil and res2.ok and res2.body ~= nil then
        local okDecode, list = pcall(noctalia.json.decode, res2.body)
        if okDecode and type(list) == "table" and list[1] ~= nil then
          result = parse({ ok = true, body = noctalia.json.encode(list[1]) })
        end
      end
      finish(result)
    end)
  end)
end

function onToggle()
  local player = noctalia.mediaPlayer()
  if player ~= nil then
    noctalia.runAsync({ "playerctl", "--player=" .. playerName(player.busName), "play-pause" })
  end
end

function onPrev()
  local player = noctalia.mediaPlayer()
  if player ~= nil then
    noctalia.runAsync({ "playerctl", "--player=" .. playerName(player.busName), "previous" })
  end
end

function onNext()
  local player = noctalia.mediaPlayer()
  if player ~= nil then
    noctalia.runAsync({ "playerctl", "--player=" .. playerName(player.busName), "next" })
  end
end

-- Start sliding the avatar away (or back) from where it is now.
local function fadeAvatar()
  fadeFrom, fadeTo, fadeStart = hidden, big and 1.0 or 0.0, noctalia.nowMs()
end

local function currentLook()
  if showLyrics then
    return "lyrics"
  elseif big then
    return "big"
  end
  return "small"
end

local function clamp01(x)
  return math.max(0, math.min(1, x))
end

local function easeOut(x) -- fast start, soft landing
  local i = 1 - clamp01(x)
  return 1 - i * i * i
end

local function easeInOut(x)
  x = clamp01(x)
  return x < 0.5 and 4 * x * x * x or 1 - (-2 * x + 2) ^ 3 / 2
end

-- Animate from whatever is on screen now to `look`.
local function goTo(look)
  if look == toLook then
    return
  end
  local now = noctalia.nowMs()
  fromLook, toLook = toLook, look
  lookStart = now
  if fromLook == "none" then
    -- Nothing to fade out: start straight at the fade-in part.
    lookStart = now - ANIM_MS * OUT_PART
  end
end

local function animating()
  return noctalia.nowMs() - lookStart < ANIM_MS or noctalia.nowMs() - lineStart < LINE_MS
end

function onCover()
  big = not big
  if not big then
    showLyrics = false
  end
  fadeAvatar()
  goTo(currentLook())
  update()
end

function onLyrics()
  showLyrics = not showLyrics
  if showLyrics then
    big = true
  end
  fadeAvatar()
  goTo(currentLook())
  update()
end

local function coverNode(size, radius)
  local inner
  if coverPath ~= nil then
    inner = ui.image({ path = coverPath, width = size, height = size, radius = radius, fit = "cover" })
  else
    inner = ui.box({ width = size, height = size, radius = radius, fill = "surface_container/0.6" })
  end
  -- A box can't hold children, so a column carries the click.
  return ui.column({ width = size, height = size, onClick = "onCover" }, { inner })
end

local function timeRow(position, length, width)
  return ui.row({ gap = 8, align = "center", width = width }, {
    ui.label({ text = fmt(position), fontSize = 11, color = "on_surface/0.7" }),
    ui.progress({ progress = length > 0 and position / length or 0, fill = "on_surface/0.85",
      track = "on_surface/0.2", radius = 2, height = 4, flexGrow = 1 }),
    ui.label({ text = length > 0 and ("-" .. fmt(length - position)) or "--:--", fontSize = 11, color = "on_surface/0.7" }),
  })
end

local function controls(playing, width)
  local function btn(glyph, handler, size)
    return ui.button({ glyph = glyph, variant = "ghost", controlSize = size or "md", onClick = handler })
  end
  -- prev / play / next in the middle, the lyrics button on the right; an
  -- empty box of the same size on the left keeps play centred.
  -- A little narrower than the time bar, so the lyrics button doesn't sit
  -- on the card's edge.
  return ui.row({ align = "center", gap = 8, width = width - 12 }, {
    ui.box({ width = 32, height = 32 }),
    ui.spacer({ flexGrow = 1 }),
    btn("media-prev", "onPrev"),
    btn(playing and "media-pause" or "media-play", "onToggle", "lg"),
    btn("media-next", "onNext"),
    ui.spacer({ flexGrow = 1 }),
    ui.button({ glyph = "message-2", variant = showLyrics and "primary" or "ghost", controlSize = "sm",
      width = 32, height = 32, onClick = "onLyrics" }),
  })
end

local function smallCard(player, artists, playing, position, length)
  local inner = SMALL_W - 32
  return ui.column({ width = SMALL_W, padding = 16, gap = 12, fill = CARD_FILL, radius = 22,
    borderWidth = 1, border = CARD_BORDER }, {
    ui.row({ gap = 14, align = "center", width = inner }, {
      coverNode(SMALL_COVER, 10),
      ui.column({ gap = 2, flexGrow = 1, justify = "center" }, {
        ui.label({ text = player.title ~= "" and player.title or "Unknown title", fontSize = 16, fontWeight = "semibold",
          color = "on_surface", maxWidth = inner - SMALL_COVER - 14, maxLines = 1 }),
        ui.label({ text = artists ~= "" and artists or " ", fontSize = 14, color = "on_surface/0.7",
          maxWidth = inner - SMALL_COVER - 14, maxLines = 1 }),
      }),
    }),
    timeRow(position, length, inner),
    controls(playing, inner),
  })
end

local function bigColumn(player, artists, playing, position, length)
  local inner = BIG_W - 28
  return ui.column({ gap = 12, align = "center", width = BIG_W }, {
    coverNode(BIG_COVER, 18),
    ui.column({ width = BIG_W, padding = 14, gap = 6, fill = CARD_FILL, radius = 22, align = "center",
      borderWidth = 1, border = CARD_BORDER }, {
      ui.label({ text = player.title ~= "" and player.title or "Unknown title", fontSize = 15, fontWeight = "semibold",
        color = "on_surface", maxWidth = inner, maxLines = 1, textAlign = "center" }),
      ui.label({ text = artists ~= "" and artists or " ", fontSize = 13, color = "on_surface/0.7",
        maxWidth = inner, maxLines = 1, textAlign = "center" }),
      timeRow(position, length, inner),
      controls(playing, inner),
    }),
  })
end

local function lyricsColumn(position)
  local rows = {}
  if lyrics == nil then
    rows[1] = ui.label({ text = "Looking for lyrics…", fontSize = 18, color = "on_surface/0.5" })
  elseif #lyrics.lines == 0 then
    rows[1] = ui.label({ text = "No lyrics for this song", fontSize = 18, color = "on_surface/0.5" })
  else
    -- The line being sung: the last one whose time has passed.
    local current = 1
    if lyrics.synced then
      for i, line in ipairs(lyrics.lines) do
        if line[1] <= position then
          current = i
        end
      end
    end
    local first = math.max(1, current - 1)
    if first ~= lyricsFirst then
      -- Only a one-line step glides; a jump (seeking) just shows up.
      if first == lyricsFirst + 1 then
        lineStart = noctalia.nowMs()
      end
      lyricsFirst = first
    end
    for i = first, math.min(#lyrics.lines, first + LYRICS_LINES - 1) do
      local text = lyrics.lines[i][2]
      if text == "" then
        text = "♪"
      end
      local now = lyrics.synced and i == current
      local before = lyrics.synced and i < current
      rows[#rows + 1] = ui.label({ text = text, fontSize = now and 22 or 20, fontWeight = "semibold",
        color = now and "on_surface" or (before and "on_surface/0.25" or "on_surface/0.4"),
        maxWidth = LYRICS_W, maxLines = 2 })
    end
  end
  -- The new lines start one line lower (where the old ones were) and glide up.
  local glide = LINE_STEP * (1 - easeOut((noctalia.nowMs() - lineStart) / LINE_MS))
  return ui.column({ width = LYRICS_W, justify = "center", height = BIG_COVER + 140 }, {
    ui.column({ width = LYRICS_W, gap = 14, translateY = glide }, rows),
  })
end

-- Wrap a look so it can fade, shrink and move as one piece.
local function moving(node, opacity, scale, dx, dy)
  return ui.column({ align = "center", opacity = opacity, scale = scale, translateX = dx or 0, translateY = dy or 0 },
    { node })
end

-- The avatar, scaled by how far it has faded (0 = full size, 1 = gone).
local function avatarNode(amount)
  local size = math.floor(AVATAR * (1 - amount) + 0.5)
  if size < 2 then
    return nil
  end
  local path = noctalia.expandPath("~/.cache/rice/avatar-round.png")
  if not noctalia.fileExists(path) then
    return nil
  end
  return ui.image({ path = path, width = size, height = size, radius = size / 2, fit = "cover",
    opacity = 1 - amount })
end

local function render(player)
  local eased = hidden * hidden * (3 - 2 * hidden) -- smoothstep
  local children = {}
  local avatar = avatarNode(eased)
  if avatar ~= nil then
    children[#children + 1] = avatar
    -- (a spacer would stretch to fill the box, so a plain box makes the gap)
    children[#children + 1] = ui.box({ width = 1, height = math.floor(AVATAR_GAP * (1 - eased)) })
  end
  if player == nil then
    desktopWidget.render(ui.column({ width = BOX_W, height = BOX_H, align = "center", justify = "end" }, children))
    return
  end

  local artists = table.concat(player.artists or {}, ", ")
  local playing = player.status == "Playing"
  local length = player.lengthMs or 0
  local position = math.min(player.positionMs or 0, length > 0 and length or math.huge)

  if showLyrics or fromLook == "lyrics" then
    fetchLyrics(player, artists)
  end

  -- The cover next to the lyrics; `shift` slides the cover right (towards
  -- where it sits on its own), `words` fades the lyrics in (0..1).
  -- The words ride along with the cover, so they never slide over it.
  local function lyricsLook(shift, words)
    return ui.row({ gap = 40, align = "start" }, {
      moving(bigColumn(player, artists, playing, position, length), 1, 1, shift, 0),
      -- (but never past the widget's edge, 50 px out, where they'd be cut off)
      moving(lyricsColumn(position), words, 1, math.min(shift + 24 * (1 - words), 50), 0),
    })
  end

  local function look(name)
    if name == "lyrics" then
      return lyricsLook(0, 1)
    elseif name == "big" then
      return bigColumn(player, artists, playing, position, length)
    end
    return smallCard(player, artists, playing, position, length)
  end

  local t = clamp01((noctalia.nowMs() - lookStart) / ANIM_MS)
  local content
  if t >= 1 or fromLook == toLook then
    -- Still wrapped, so every opacity/offset is set back to rest explicitly
    -- (Noctalia keeps a node's last opacity when a render leaves it out).
    content = moving(look(toLook), 1, 1, 0, 0)
  elseif (fromLook == "big" and toLook == "lyrics") or (fromLook == "lyrics" and toLook == "big") then
    -- Same cover on both sides: slide it, and fade the words in or out.
    local e = easeInOut(t)
    if toLook == "lyrics" then
      -- the words wait until the cover is nearly there, so they never touch it
      content = lyricsLook(LYRICS_SHIFT * (1 - e), easeOut((t - 0.6) / 0.4))
    else
      content = lyricsLook(LYRICS_SHIFT * e, 1 - easeOut(t / 0.5))
    end
  elseif t < OUT_PART and fromLook ~= "none" then
    -- The old look sinks and fades away...
    local e = easeInOut(t / OUT_PART)
    -- (stops at 0.12, and the new look starts there, so no frame is empty)
    content = moving(look(fromLook), 1 - 0.88 * e, 1 - 0.05 * e, 0, 10 * e)
  else
    -- ...then the new one rises and fades in.
    local e = easeOut((t - OUT_PART) / (1 - OUT_PART))
    content = moving(look(toLook), 0.12 + 0.88 * e, 0.95 + 0.05 * e, 0, 14 * (1 - e))
  end

  children[#children + 1] = content
  desktopWidget.render(ui.column({ width = BOX_W, height = BOX_H, align = "center", justify = "end" }, children))
end

function update()
  desktopWidget.setWantsSecondTicks(true)

  -- Move the avatar fade along; ask for a frame per screen refresh while it
  -- is moving, and stop asking once it has arrived.
  local t = (noctalia.nowMs() - fadeStart) / FADE_MS
  if t >= 1 then
    hidden = fadeTo
  else
    hidden = fadeFrom + (fadeTo - fadeFrom) * math.max(t, 0)
  end

  local player = noctalia.mediaPlayer()
  local show = player ~= nil and player.status ~= "Stopped" and (player.title ~= "" or player.artUrl ~= "")
  if not show then
    -- Nothing playing: just the avatar, and the song closes again.
    if big then
      big, showLyrics = false, false
      fadeAvatar()
    end
    fromLook, toLook = "none", "none"
    render(nil)
    desktopWidget.setNeedsFrameTick(hidden ~= fadeTo)
    return
  end
  fetchCover(player.artUrl or "", playerName(player.busName))
  goTo(currentLook()) -- the card fading in when a song starts
  render(player)
  -- Ask for a frame per screen refresh while something moves (render may
  -- just have started the lyrics glide), and stop once it has all arrived.
  desktopWidget.setNeedsFrameTick(hidden ~= fadeTo or animating())
end

-- Called every screen refresh while an animation runs.
function onFrameTick(_deltaMs)
  update()
end
