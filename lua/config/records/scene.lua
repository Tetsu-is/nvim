local ink, paper, red = 0x241E3A, 0xF6DFAC, 0xC84638
local scene = require("config.dashboard.canvas")(449, paper)
-- Horizontal placement boundaries are visible across the sleeve on fractional-DPI displays.
scene.whole_frames = true
local box, oval, text, rand = scene.box, scene.oval, scene.text, scene.rand

local function sleeve()
  oval(116, 92, 62, 61, 0xD3A378)
  oval(114, 89, 62, 62, ink)
  for r = 57, 23, -4 do
    oval(114, 89, r, r, 0x51445A)
    oval(114, 89, r - 1, r - 1, ink)
  end
  oval(114, 89, 22, 22, red)
  oval(114, 89, 14, 14, 0xF6AF62)
  box(14, 31, 122, 122, 0xAC775E)
  box(11, 28, 122, 122, 0x4A3862)
  for i, color in ipairs({ 0x674484, 0xA05B93, 0xDE738B, 0xFE966E, 0xFFB05B }) do
    box(12, 39 + i * 10, 120, 10, color)
  end
  oval(83, 84, 23, 23, 0xFFF09A)
  for i = 0, 3 do
    box(59, 85 + i * 4, 48, 1 + i % 2, 0xF4826C)
  end
  box(12, 100, 120, 49, 0x61428A)
  for i = 0, 91 do
    box(12 + rand(106), 101 + rand(46), 1 + rand(14), 1, i % 2 == 1 and 0xAC5D91 or 0xDB8185)
  end
  for _ = 1, 18 do
    box(69 + rand(21), 102 + rand(32), 4 + rand(10), 1, 0xFFCA75)
  end
  for x = 13, 131, 6 do
    local h = 3 + rand(11)
    box(x, 103 - h, 6, h, ink)
    if rand(2) == 1 then
      box(x + 2, 105 - h, 1, 2, paper)
    end
  end
  scene.polygon(ink, { 12, 128, 49, 122, 66, 131, 105, 138, 132, 133, 132, 149, 12, 149 })
  scene.polygon(ink, { 23, 134, 36, 84, 39, 84, 29, 134 })
  for _, tip in ipairs({ { 15, 71 }, { 14, 88 }, { 23, 101 }, { 46, 64 }, { 58, 75 }, { 61, 91 }, { 48, 100 } }) do
    local x, y = unpack(tip)
    local mid, top = (37 + x) / 2, math.min(84, y)
    scene.polygon(ink, { 37, 84, mid, top - 6, x, y, mid, top })
  end
  text(19, 36, "NIGHT", paper, 2)
  text(19, 52, "BUILD", paper, 2)
end

function scene.menu_y(i)
  return 48 + 16 * (i - 1) + (i > 3 and 6 or 0)
end

function scene.track_id(i)
  return (i > 3 and "B" or "A") .. ((i - 1) % 3 + 1)
end

box(0, 0, scene.width, 3, red)
box(0, 177, scene.width, 3, ink)
text(12, 10, "NEOVIM RECORDS", ink)
text(221, 10, "STEREO / 33 RPM", ink)
box(12, 21, 296, 1, ink)
box(12, 156, 296, 1, ink)
sleeve()
scene.block(11, 27, 168, 127)
text(187, 29, "TRACK LIST", red)
box(187, 40, 120, 1, red)
text(78, 163, "NOW PLAYING", red)
local bars = {}
for i = 1, 46 do
  bars[i] = 2 + rand(11)
end

scene.choices(function(i, item, active)
  local y = scene.menu_y(i)
  if active then
    box(183, y - 4, 128, 15, ink)
    text(12, 163, "NV-00" .. i, ink)
    for j, h in ipairs(bars) do
      box(171 + (j - 1) * 3, 171 - h, 2, h, j <= 8 * i and red or ink)
    end
  end
  text(187, y, scene.track_id(i), active and 0xFFAD70 or red)
  text(204, y, item.text, active and paper or ink)
  text(300, y, item.key:upper(), active and paper or ink)
end)

return scene
