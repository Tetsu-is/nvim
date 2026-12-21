local ink, gold, cream = 0x10172D, 0xFFCA57, 0xFFF0BC
local scene = require("config.dashboard.canvas")(341, ink)
local box, oval, text, rand = scene.box, scene.oval, scene.text, scene.rand

local function skyline()
  box(0, 0, 320, 30, 0x39376D)
  box(0, 30, 320, 18, 0x645193)
  box(0, 48, 320, 13, 0xAC668D)
  box(0, 61, 320, 15, 0xEC807A)
  box(0, 76, 320, 20, 0xFFB66E)
  box(0, 96, 320, 60, 0x7D526D)
  oval(257, 68, 18, 18, 0xFFE69C)
  for _ = 1, 18 do
    box(195 + rand(125), 28 + rand(51), 4 + rand(24), 1, 0xF8A691)
  end
  scene.city(125, 18, 30, 0x62426E, 0xFFAD7D)
  scene.city(127, 8, 32, 0x2A2A50, 0xFFD581)
  for x = 203, 319 do
    box(x, 37 + math.floor(12 * math.sin((x - 162) / 52) + 0.5), 1, 1, ink)
  end
  box(291, 20, 4, 106, ink)
  box(277, 36, 33, 3, ink)
  scene.line(291, 53, 278, 39, ink)
  scene.line(295, 54, 307, 39, ink)
  box(0, 0, 320, 9, ink)
  box(0, 9, 320, 3, 0x342847)
  box(216, 11, 73, 3, cream)
  box(219, 14, 68, 1, 0xBC8072)
end

local function platform()
  box(0, 123, 320, 38, 0xD6BED0)
  box(0, 126, 320, 4, 0xF8D6B2)
  box(0, 147, 320, 5, 0x337BB0)
  for x = -14, 319, 52 do
    box(x, 131, 31, 14, 0x515B7C)
    box(x + 1, 132, 29, 11, 0xFFD689)
    box(x + 15, 131, 2, 14, 0x57556E)
    for _ = 1, 3 do
      local u = x + 4 + rand(23)
      oval(u, 138 + rand(3), 2, 2, 0x905768)
      box(u - 2, 141, 5, 3, 0x905768)
    end
    box(x + 34, 129, 15, 29, 0x83829A)
    box(x + 35, 132, 5, 10, cream)
    box(x + 43, 132, 5, 10, cream)
  end
  box(0, 157, 320, 23, 0x46344C)
  box(0, 159, 320, 2, 0xB28777)
  box(0, 164, 320, 4, 0xDDA14E)
  for x = 0, 319, 6 do
    box(x, 164, 1, 4, 0x865057)
  end
  for x = 0, 319, 34 do
    scene.line(x, 169, x - 6, 179, 0x211E3B)
  end
  box(231, 91, 4, 71, ink)
  box(277, 91, 4, 71, ink)
  box(220, 92, 72, 19, ink)
  box(222, 94, 68, 15, cream)
  text(239, 96, "NEOVIM", ink)
  box(222, 105, 68, 3, 0x43B597)
end

skyline()
platform()
scene.block(200, 0, 120, 123)
scene.block(0, 123, 320, 57)
box(36, 8, 5, 10, ink)
box(170, 8, 5, 10, ink)
box(9, 16, 190, 104, 0x090F1C)
box(11, 18, 186, 100, 0x394059)
box(13, 20, 182, 96, ink)
box(16, 23, 14, 11, 0x65E0BD)
text(21, 25, "N", ink)
text(36, 25, "DEPARTURES", cream)
text(157, 25, "23:48", gold)

scene.departures = { "23:49", "23:51", "23:52", "23:55", "23:57", "00:01" }
local lines = { 0x55D6B0, 0xE06E87, 0x70AFFF, 0xF9B976, 0xA98ADA, 0xB1CEDE }
function scene.menu_y(i)
  return 39 + (i - 1) * 13
end

scene.choices(function(i, item, active)
  local y = scene.menu_y(i)
  local fg = active and ink or 0xC7D1DF
  box(16, y - 2, 176, 11, active and gold or 0x1A2238)
  box(17, y - 2, 4, 11, lines[i])
  text(25, y, scene.departures[i], active and ink or gold)
  text(63, y, item.key:upper(), active and ink or lines[i])
  text(77, y, item.text, fg)
  text(180, y, tostring(i), fg)
  if active then
    text(171, y, ">", ink)
  end
end)

return scene
