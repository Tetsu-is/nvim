local scene = require("config.records.scene")
local tracks = require("config.dashboard.menu")

return require("config.dashboard.panel")(scene, {
  title = "NEOVIM RECORDS",
  ink = 0x241E3A,
  accent = 0xC84638,
  selection = 0x241E3A,
  x = 183,
  width = 128,
  prefix = scene.track_id,
  decorate = function(put, row, left, _, area)
    local margin = area.left + math.floor(12 * area.width / scene.width)
    local length = area.width - 2 * (margin - area.left)
    local title, speed = "NEOVIM RECORDS", "STEREO / 33 RPM"
    put(row(13), margin, title .. (" "):rep(length - #title - #speed) .. speed)
    put(row(32), left, "TRACK LIST", "DashboardAccent")
    return function(buf, ns, index)
      local bars = math.floor(length / 2)
      local played = math.floor(bars * index / #tracks)
      local status = "NV-00" .. index .. "  NOW PLAYING"
      vim.api.nvim_buf_set_extmark(buf, ns, row(166) - 1, 0, {
        virt_text_win_col = margin,
        virt_text = {
          { status .. (" "):rep(length - bars - #status), "DashboardAccent" },
          { ("|"):rep(played), "DashboardAccent" },
          { ("|"):rep(bars - played), "DashboardText" },
        },
      })
    end
  end,
})
