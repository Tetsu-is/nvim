local scene = require("config.mario.scene")
local sprites = require("config.mario.sprites")
local api = vim.api
local mushroom = { { "▟", "MarioCap" }, { "▀", "MarioStem" }, { "▙", "MarioCap" } }
local display_width = scene.height * 4 / 3
local menu_width = 0
for _, item in ipairs(sprites.menu) do
  menu_width = math.max(menu_width, vim.api.nvim_strwidth(item.text))
end

local function frame(width, height, size)
  local ratio = 2
  if size.cell_width > 0 and size.cell_height > 0 then
    ratio = size.cell_height / size.cell_width
  end
  local cols = math.min(width, math.floor(height * ratio * 4 / 3 + 0.5))
  local rows = math.min(height, math.floor(width / ratio * 3 / 4 + 0.5))
  -- Keep the selector clear of the hill and give each choice its own row.
  if width < 48 or rows * sprites.menu.spacing < scene.height then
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
    colors = sprites.colors,
    background = "MarioSky",
    scene = { frames = { pixels }, top = box.top, width = width, height = height - box.top, transparent = "." },
    blocks = {
      {
        pixels = sprites.logo,
        top = top,
        left = math.floor((width - cols) / 2),
        width = cols,
        height = box.top + row(scene.logo_y + #sprites.logo) - top,
      },
      { pixels = terrain, top = height - row(#terrain), left = 0, width = width, height = row(#terrain) },
    },
  }
end

local function text_rows(width, height, box, actions)
  local items = {}
  local highlights = { R = "MarioCap", P = "MarioCopyright" }
  local function row(y)
    return box.top + math.floor(box.height * y / scene.height) + 1
  end
  local function place(y, fields)
    local text, col = {}, 0
    for _, field in ipairs(fields) do
      local x, value, color = unpack(field)
      if not box then
        value = value:sub(1, width)
      end
      local len = vim.api.nvim_strwidth(value)
      local center = width / 2
      if box then
        center = center + (x + len * 4 - scene.width / 2) * box.width / display_width
      end
      local left = math.max(col, math.floor(center - len / 2))
      text[#text + 1] = { (" "):rep(left - col), hl = "MarioSky" }
      text[#text + 1] = { value, hl = not box and "MarioBrick" or highlights[color] or "MarioSky" }
      col = left + len
    end
    text[#text + 1] = { (" "):rep(width - col), hl = "MarioSky" }
    items[y] = { text = text }
  end

  local first = math.max(1, math.floor((height - #sprites.menu) / 2) + 1)
  if box then
    local hud_bottom = math.max(box.top + 2, math.min(row(20), row(scene.logo_y) - 1))
    for _, line in ipairs(sprites.lines) do
      local y = row(line.y + 3.5)
      if line.y == 8 then
        y = math.min(y, hud_bottom - 1)
      elseif line.y == 16 then
        y = hud_bottom
      elseif line.y == scene.logo_y + #sprites.logo then
        y = math.max(y, box.top + math.floor(box.height * line.y / scene.height + 0.5) + 1)
      end
      place(y, line)
    end
  elseif first >= 4 then
    for i, text in ipairs({ "  SUPER  ", " NEOVIM BROS. " }) do
      place(first - 4 + i, { { 0, text } })
    end
  end

  local label_width = math.min(menu_width, math.max(1, width - 1))
  local left = math.min(width - label_width, math.floor((width - label_width + 5) / 2))
  local menu = { left = left, rows = {} }
  for i, item in ipairs(sprites.menu) do
    local y = box and row(scene.menu_y(i) + 3.5) or first + i - 1
    local text = (" "):rep(left) .. item.text:sub(1, label_width)
    menu.rows[i] = y
    items[y] = {
      text = { { text .. (" "):rep(width - #text), hl = "MarioSky" } },
      key = item.key,
      action = actions[item.key],
    }
  end
  for y = 1, math.max(height, #sprites.menu) do
    if not items[y] then
      items[y] = { text = { { (" "):rep(width), hl = "MarioSky" } } }
    end
  end
  return items, menu
end

return function(width, height, size, actions)
  local colors = sprites.colors
  api.nvim_set_hl(0, "MarioSky", { fg = colors.W, bg = colors["."], bold = true })
  api.nvim_set_hl(0, "MarioBrick", { fg = colors.P, bg = colors.R, bold = true })
  api.nvim_set_hl(0, "MarioCopyright", { fg = colors.P, bg = colors["."], bold = true })
  api.nvim_set_hl(0, "MarioCap", { fg = colors.R, bg = colors["."] })
  api.nvim_set_hl(0, "MarioStem", { fg = colors.R, bg = colors.P })
  local box = frame(width, height, size)
  local items, menu = text_rows(width, height, box, actions)
  local art = box and layers(width, height, box)
  function menu.mark(buf, ns, index, graphics)
    local marker = graphics and art.marker or menu.left - 5
    api.nvim_buf_set_extmark(buf, ns, menu.rows[index] - 1, 0, {
      virt_text_win_col = math.max(0, marker),
      virt_text = menu.left >= 4 and mushroom or { { "▀", "MarioStem" } },
      priority = 200,
    })
  end
  return items, menu, art
end
