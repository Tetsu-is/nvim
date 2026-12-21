local wall, dark, wood = 0x402737, 0x261D31, 0xA85B37
local paper, ink = 0xFFEDBE, 0x512F2E
local scene = require("config.dashboard.canvas")(377, wall)
local box, oval, text, rand = scene.box, scene.oval, scene.text, scene.rand

local function window()
  box(6, 7, 145, 118, dark)
  box(10, 11, 137, 110, 0x265075)
  scene.city(119, 32, 43, 0x183753, 0xFCBC65)
  for _ = 1, 140 do
    local x, y = 12 + rand(133), 11 + rand(101)
    scene.line(x, y, x - 2, y + 5, 0x50869A)
  end
  for _, x in ipairs({ 15, 70, 137 }) do
    box(x, 8, 4, 113, wall)
  end
  box(8, 40, 141, 3, wall)
  box(0, 119, 152, 8, wood)
  box(0, 126, 155, 3, dark)
  box(41, 0, 2, 26, dark)
  oval(42, 34, 7, 7, 0xFFF39F)
  scene.polygon(0xC56134, { 33, 19, 51, 19, 65, 34, 18, 34 })
  box(18, 33, 47, 3, 0xFFB35A)
end

local function counter()
  box(0, 135, 320, 6, 0xF39C58)
  box(0, 141, 320, 24, wood)
  box(0, 165, 320, 15, 0x522836)
  for _ = 1, 40 do
    box(rand(320), 140 + rand(22), 4 + rand(22), 1, 0xD67C42)
  end
  for i = 0, 11 do
    local x, y = 5 + rand(48), 77 + rand(34)
    scene.line(29, 123, x, y, 0x588764)
    oval(x, y, 5, 8, i % 2 == 1 and 0x55926B or 0x32615B)
  end
  box(13, 116, 33, 5, 0xEE9754)
  box(16, 121, 27, 17, 0xBD533D)
  box(19, 121, 4, 17, 0xF78449)
  oval(94, 146, 36, 6, 0x673238)
  oval(94, 143, 34, 5, 0xE6AB75)
  oval(94, 142, 27, 3, 0xFFE6AB)
  oval(117, 127, 12, 10, paper)
  oval(117, 127, 8, 6, wood)
  box(71, 114, 44, 19, paper)
  oval(93, 133, 21, 8, paper)
  box(73, 119, 4, 14, 0xEAB573)
  oval(93, 114, 22, 5, 0xFFF6CF)
  oval(93, 115, 18, 3, 0x69332C)
  text(82, 123, ":wq", ink)
  for j = 0, 2 do
    for n = 0, 18 do
      box(83 + j * 10 + math.floor(2 * math.sin(n * 0.36 + j) + 0.5), 106 - n - j * 3, 2, 1, 0xD5CEAA)
    end
  end
end

window()
counter()
scene.block(0, 0, 155, 180)
box(160, 12, 148, 162, dark)
box(155, 7, 148, 162, paper)
for x = 155, 301, 6 do
  box(x, 167, 3, 4, paper)
end
text(182, 15, "CAFE :wq", ink, 2)
text(191, 33, "ORDER NO. 006", 0xAC593D)
for x = 164, 296, 4 do
  box(x, 43, 2, 1, 0xAF8059)
  box(x, 132, 2, 1, 0xAF8059)
end
text(166, 139, "TOTAL", ink)
local x = 168
while x < 292 do
  box(x, 152, 1 + rand(2), 9, ink)
  x = x + 2 + rand(3)
end

function scene.menu_y(i)
  return 49 + (i - 1) * 14
end

local function order(i, item, active)
  local y = scene.menu_y(i)
  if active then
    box(162, y - 2, 134, 12, 0xB4442E)
    text(167, y, ">", paper)
  end
  text(178, y, item.text, active and paper or ink)
  text(285, y, item.key:upper(), active and paper or ink)
end

function scene.receipt(ms)
  local total = ms and ms > 0 and ("%.0f MS"):format(ms) or "-- MS"
  if total ~= scene.total then
    scene.total = total
    box(207, 139, 87, 7, paper)
    text(293 - 6 * #total, 139, total, ink)
    scene.choices(order)
  end
end

return scene
