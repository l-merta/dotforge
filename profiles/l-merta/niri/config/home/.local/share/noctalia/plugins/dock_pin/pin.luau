--!nonstrict
-- "Pin to dock" inside the normal app search: one extra row right under the
-- app that matches best, "Pin Spotify to dock" (or "Unpin ... from dock").
-- Enter on it pins or unpins the app; the dock updates right away.
-- (Also answers /pin <name>.)
local dock = require("./common.luau")

function onQuery(text)
  dock.query(text, function()
    local query = string.match(text, "^%s*(.-)%s*$")
    local best, bestScore = nil, nil
    if query ~= "" then
      for _, app in ipairs(dock.apps()) do
        local s = dock.nameScore(query, app)
        if s ~= nil and (bestScore == nil or s > bestScore) then
          best, bestScore = app, s
        end
      end
    end
    local results = {}
    if best ~= nil then
      local pinned = dock.isPinned(best, dock.pinnedList())
      results[1] = dock.row(best, pinned, bestScore + dock.NAME_PRIORITY - 0.01, true)
    end
    launcher.setResults(text, results)
  end)
end

function onActivate(id)
  dock.toggle(id)
end
