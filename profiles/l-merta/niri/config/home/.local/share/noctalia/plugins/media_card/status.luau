--!nonstrict
-- Small status row at the top of the lock screen, like a phone: network,
-- Bluetooth and the volume in %. Checked every few seconds with the normal
-- tools (nmcli, bluetoothctl, wpctl); anything that isn't installed or
-- doesn't answer is simply left out.

local net = nil -- "wifi", "ethernet" or "off"
local bt = nil -- true / false / nil (no adapter)
local vol = nil -- 0..150, or nil
local muted = false
local lastCheck = -100000

local function check()
  noctalia.runAsync({ "sh", "-c", "nmcli -t -f TYPE,STATE device 2>/dev/null" }, function(r)
    local out = r.stdout or ""
    if out == "" then
      net = nil -- no NetworkManager: leave the icon out
      update()
      return
    end
    local kind = "off"
    for line in string.gmatch(out .. "\n", "([^\n]*)\n") do
      local t, s = string.match(line, "^([^:]*):(.*)$")
      if s == "connected" then
        if t == "wifi" then
          kind = "wifi"
        elseif t == "ethernet" and kind ~= "wifi" then
          kind = "ethernet"
        end
      end
    end
    net = kind
    update()
  end)
  -- bluetoothctl can hang when there is no adapter, so give it a second.
  noctalia.runAsync({ "sh", "-c", "timeout 1 bluetoothctl show 2>/dev/null | grep -m1 Powered" }, function(r)
    local out = r.stdout or ""
    if string.find(out, "yes", 1, true) then
      bt = true
    elseif string.find(out, "no", 1, true) then
      bt = false
    else
      bt = nil
    end
    update()
  end)
  noctalia.runAsync({ "sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null" }, function(r)
    local v = string.match(r.stdout or "", "Volume:%s*([%d%.]+)")
    vol = v and math.floor(tonumber(v) * 100 + 0.5) or nil
    muted = string.find(r.stdout or "", "MUTED", 1, true) ~= nil
    update()
  end)
end

local function icon(glyph)
  return ui.glyph({ name = glyph, color = "on_surface/0.85" })
end

function update()
  desktopWidget.setWantsSecondTicks(true)
  local now = noctalia.nowMs()
  if now - lastCheck > 5000 then
    lastCheck = now
    check()
  end

  local items = {}
  if net == "wifi" then
    items[#items + 1] = icon("wifi")
  elseif net == "ethernet" then
    items[#items + 1] = icon("network")
  elseif net == "off" then
    items[#items + 1] = icon("wifi-off")
  end
  if bt ~= nil then
    items[#items + 1] = icon(bt and "bluetooth" or "bluetooth-off")
  end
  if vol ~= nil then
    items[#items + 1] = ui.row({ gap = 4, align = "center" }, {
      icon(muted and "volume-off" or (vol < 35 and "volume-2" or "volume")),
      ui.label({ text = tostring(vol) .. "%", fontSize = 13, color = "on_surface/0.85" }),
    })
  end
  desktopWidget.render(ui.row({ width = 400, height = 40, gap = 16, align = "center", justify = "center" }, items))
end
