--!nonstrict
-- /dock in the launcher: every app with whether it's on the dock. With
-- nothing typed the pinned apps come first, then the rest A to Z; type to
-- narrow it down. Enter pins or unpins.
local dock = require("./common.luau")

function onQuery(text)
  dock.query(text, function()
    local query = string.match(text, "^%s*(.-)%s*$")
    local list = dock.pinnedList()
    local results = {}
    for i, app in ipairs(dock.apps()) do
      local pinned = dock.isPinned(app, list)
      if query == "" then
        -- keep A to Z inside each group
        results[#results + 1] = dock.row(app, pinned, (pinned and 100000 or 0) - i, false)
      else
        local s = dock.nameScore(query, app)
        if s ~= nil then
          results[#results + 1] = dock.row(app, pinned, s, false)
        end
      end
    end
    launcher.setResults(text, results)
  end)
end

function onActivate(id)
  dock.toggle(id)
end
