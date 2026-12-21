local scene = require("config.station.scene")

return require("config.dashboard.panel")(scene, {
  title = "NEOVIM STATION",
  ink = 0xC7D1DF,
  accent = 0xFFCA57,
  selection = 0xFFCA57,
  x = 16,
  width = 176,
  prefix = function(i)
    return scene.departures[i]
  end,
  decorate = function(put, row, left, span)
    local title = "NEOVIM  DEPARTURES"
    put(row(28), left, title .. (" "):rep(span - #title - 5) .. "23:48", "DashboardAccent")
  end,
})
