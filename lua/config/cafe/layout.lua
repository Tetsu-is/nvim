local scene = require("config.cafe.scene")

local layout = require("config.dashboard.panel")(scene, {
  title = "CAFE :wq",
  paper = 0xFFEDBE,
  ink = 0x512F2E,
  accent = 0xAC593D,
  selection = 0xB4442E,
  x = 162,
  width = 134,
  decorate = function(put, row, left, span)
    local function centered(text)
      local margin = math.floor((span - #text) / 2)
      return (" "):rep(margin) .. text .. (" "):rep(span - #text - margin)
    end
    for y = row(12), row(159) do
      put(y, left, (" "):rep(span))
    end
    put(row(21), left, centered("CAFE :wq"))
    put(row(36), left, centered("ORDER NO. 006"), "DashboardAccent")
    put(row(142), left, "TOTAL" .. (" "):rep(span - 5 - #scene.total) .. scene.total, "DashboardAccent")
    put(row(157), left, centered(("|| |"):rep(math.floor((span - 2) / 4))))
  end,
})

return function(...)
  local ms = package.loaded.lazy and require("lazy").stats().startuptime
  scene.receipt(ms)
  return layout(...)
end
