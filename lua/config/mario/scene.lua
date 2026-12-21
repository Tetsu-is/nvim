local sprites = require("config.mario.sprites")
local M = { width = 256, height = 224, logo_y = 24 }

local function stamp(rows, sprite, left, top)
  for y, line in ipairs(sprite) do
    local row = rows[top + y]
    for start, run in line:gmatch("()([^.]+)") do
      local x = left + start
      row = row:sub(1, x - 1) .. run .. row:sub(x + #run)
    end
    rows[top + y] = row
  end
end

local function glyph(char, color)
  if char == "●" then
    return sprites.coin
  end
  local rows = {}
  for y, mask in ipairs(assert(sprites.font[char], "Missing dashboard glyph: " .. char)) do
    local row = ""
    for x = 7, 0, -1 do
      row = row .. (bit.band(mask, bit.lshift(1, x)) ~= 0 and color or ".")
    end
    rows[y] = row
  end
  return rows
end

local function title()
  local rows = {}
  local menu_x
  for y = 1, M.height do
    rows[y] = ("."):rep(M.width)
  end
  stamp(rows, sprites.logo, math.floor((M.width - #sprites.logo[1]) / 2), M.logo_y)
  for _, line in ipairs(sprites.lines) do
    for _, field in ipairs(line) do
      local x, text, color = unpack(field)
      if line.key then
        menu_x = x
      end
      for i, char in ipairs(vim.fn.split(text, "\\zs")) do
        stamp(rows, glyph(char, color or "W"), x + (i - 1) * 8, line.y)
      end
    end
  end
  return rows, menu_x
end

local panel, menu_x = title()

local function landscape(width)
  local hill, bush, player, tile = sprites.hill, sprites.bush, sprites.player, sprites.ground
  local rows = {}
  local margin = math.floor(width * 0.073)
  for y = 1, #hill do
    rows[y] = ("."):rep(width)
  end
  local offset = -margin % #tile[1]
  for y = 1, 24 do
    local line = tile[(y - 1) % #tile + 1]
    rows[#rows + 1] = line:rep(math.ceil((width + offset) / #line)):sub(offset + 1, offset + width)
  end

  stamp(rows, hill, margin, 0)
  stamp(rows, bush, width - margin - #bush[1] - 8, #hill - #bush)
  stamp(rows, player, margin + 42, #hill - #player + 1)
  return rows
end

function M.compose(width, height)
  -- Orca stores only one image per cell, even where the second image is transparent.
  local terrain = landscape(width)
  local pixels = {}
  local sky = ("."):rep(width)
  for y = 1, height - #terrain do
    pixels[y] = sky
  end
  vim.list_extend(pixels, terrain)
  local left = math.floor((width - M.width) / 2)
  stamp(pixels, panel, left, 0)
  return pixels, terrain, left + menu_x
end

return M
