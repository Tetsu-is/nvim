local scene = require("config.mario.scene")
local sprites = require("config.mario.sprites")
local display_width = scene.height * 4 / 3

local function frame(width, height, size)
  local ratio = 2
  if size.cell_width > 0 and size.cell_height > 0 then
    ratio = size.cell_height / size.cell_width
  end
  local cols = math.min(width, math.floor(height * ratio * 4 / 3 + 0.5))
  local rows = math.min(height, math.floor(width / ratio * 3 / 4 + 0.5))
  if width < 32 or height < 16 or rows < 12 then
    return nil
  end
  return { width = cols, height = rows, top = math.ceil((height - rows) / 2) }
end

local function layers(width, height, box)
  local function row(y)
    return math.floor(box.height * y / scene.height + 0.5)
  end
  -- Extend the ground instead of stretching the reference screen.
  local dots = math.floor(width / box.width * scene.height * 4 / 3 + 0.5)
  local rows = math.floor((height - box.top) * scene.height / box.height + 0.5)
  local pixels, terrain, menu_x = scene.compose(dots, rows)
  local scale = width / dots
  local cols = math.floor(box.width * #sprites.logo[1] / display_width + 0.5)
  local top = math.max(2, box.top + row(scene.logo_y))
  return {
    -- Center the mushroom 12 dots before the text, leaving room for all three cells.
    marker = math.floor(math.min((menu_x - 12) * scale - 1, menu_x * scale - 4)),
    scene = { pixels = pixels, top = box.top, width = width, height = height - box.top },
    logo = {
      pixels = sprites.logo,
      top = top,
      left = math.floor((width - cols) / 2),
      width = cols,
      height = box.top + row(scene.logo_y + #sprites.logo) - top,
    },
    terrain = { pixels = terrain, top = height - row(#terrain), left = 0, width = width, height = row(#terrain) },
  }
end

local function text_rows(width, height, box, actions)
  local items, menu = {}, {}
  local highlights = { R = "MarioCap", P = "MarioCopyright" }
  local function place(y, fields, key)
    local text, col = {}, 0
    for _, field in ipairs(fields) do
      local x, value, color = unpack(field)
      if not box then
        value = value:sub(1, math.max(1, width - (key and 2 or 0)))
      end
      local len = vim.api.nvim_strwidth(value)
      local center = width / 2
      if box then
        center = center + (x + len * 4 - scene.width / 2) * box.width / display_width
      end
      local left = math.max(col, math.floor(center - len / 2))
      if key then
        menu.left, menu[key] = left, y
      end
      text[#text + 1] = { (" "):rep(left - col), hl = "MarioSky" }
      text[#text + 1] = { value, hl = not box and not key and "MarioBrick" or highlights[color] or "MarioSky" }
      col = left + len
    end
    text[#text + 1] = { (" "):rep(width - col), hl = "MarioSky" }
    items[y] = { text = text, key = key, action = actions[key] }
  end

  if box then
    local function row(y)
      return box.top + math.floor(box.height * y / scene.height) + 1
    end
    local hud_bottom = math.max(2, math.min(row(20), row(scene.logo_y) - 1))
    for _, line in ipairs(sprites.lines) do
      local y = row(line.y + 3.5)
      if line.y == 8 then
        y = math.min(y, hud_bottom - 1)
      elseif line.y == 16 then
        y = hud_bottom
      elseif line.y == scene.logo_y + #sprites.logo then
        y = math.max(y, box.top + math.ceil(box.height / 2) + 1)
      elseif line.key == "g" then
        y = math.max(y, menu.f + 1)
      end
      place(y, line, line.key)
    end
  else
    local first = math.max(1, math.floor(height / 2))
    for _, line in ipairs(sprites.lines) do
      if line.key then
        place(first + (line.key == "g" and 1 or 0), line, line.key)
      end
    end
    if first >= 4 then
      for i, text in ipairs({ "  SUPER  ", " NEOVIM BROS. " }) do
        place(first - 4 + i, { { 0, text } })
      end
    end
  end
  for y = 1, math.max(height, 2) do
    if not items[y] then
      items[y] = { text = { { (" "):rep(width), hl = "MarioSky" } } }
    end
  end
  return items, menu
end

return function(width, height, size, actions)
  local box = frame(width, height, size)
  local items, menu = text_rows(width, height, box, actions)
  return items, menu, box and layers(width, height, box)
end
