local api = vim.api
local choices = require("config.dashboard.menu")

local function frame(scene, width, height, size)
  local ratio = 2
  if size.cell_width > 0 and size.cell_height > 0 then
    ratio = size.cell_height / size.cell_width
  end
  local aspect = ratio * scene.width / scene.height
  local cols = math.min(width, math.floor(height * aspect + 0.5))
  local rows = math.min(height, math.floor(width / aspect + 0.5))
  if cols < 56 or rows < 14 then
    return
  end
  local left, top = math.floor((width - cols) / 2), math.floor((height - rows) / 2)
  local blocks = {}
  for _, block in ipairs(scene.blocks) do
    local x = math.floor(block.x * cols / scene.width)
    local y = math.floor(block.y * rows / scene.height)
    blocks[#blocks + 1] = {
      pixels = block.pixels,
      top = top + y,
      left = left + x,
      width = math.floor((block.x + #block.pixels[1]) * cols / scene.width) - x,
      height = math.floor((block.y + #block.pixels) * rows / scene.height) - y,
    }
  end
  return {
    colors = scene.colors,
    background = "DashboardBackground",
    scene = {
      frames = scene.frames,
      whole_frames = scene.whole_frames,
      top = top,
      left = left,
      width = cols,
      height = rows,
    },
    blocks = blocks,
  }
end

local function highlights(background, style)
  local paper = style.paper or background
  api.nvim_set_hl(0, "DashboardBackground", { bg = background })
  api.nvim_set_hl(0, "DashboardText", { fg = style.ink, bg = paper, bold = true })
  api.nvim_set_hl(0, "DashboardAccent", { fg = style.accent, bg = paper, bold = true })
  api.nvim_set_hl(0, "DashboardSelection", { fg = paper, bg = style.selection, bold = true })
end

return function(scene, style)
  return function(width, height, size, actions)
    highlights(scene.colors["."], style)
    local layers = frame(scene, width, height, size)
    local area = layers and layers.scene
    local function row(y)
      return area.top + math.floor(y * area.height / scene.height) + 1
    end

    local items = {}
    local function put(y, col, text, hl)
      local item = {
        text = {
          { (" "):rep(col), hl = "DashboardBackground" },
          { text, hl = hl or "DashboardText" },
          { (" "):rep(width - col - #text), hl = "DashboardBackground" },
        },
      }
      items[y] = item
      return item
    end

    local first = math.max(1, math.floor((height - #choices) / 2) + 1)
    local span = area and math.floor(area.width * style.width / scene.width + 0.5) or math.min(width, 24)
    local left = area and area.left + math.floor(area.width * style.x / scene.width) or math.floor((width - span) / 2)
    local menu = { left = left, rows = {} }
    local footer
    if area then
      footer = style.decorate(put, row, left, span, area)
    elseif first > 1 then
      local title = style.title:sub(1, width)
      put(math.max(1, first - 2), math.floor((width - #title) / 2), title, "DashboardAccent")
    end

    local labels = {}
    for i, item in ipairs(choices) do
      local y = area and row(scene.menu_y(i) + 3.5) or first + i - 1
      local key = item.key:upper()
      local label = style.prefix and (style.prefix(i) .. " " .. item.text) or item.text
      if #label + 2 <= span then
        label = label .. (" "):rep(span - #label - 1) .. key
      else
        label = (key .. " " .. item.text):sub(1, span)
      end
      local entry = put(y, left, label)
      entry.key, entry.action = item.key, actions[item.key]
      menu.rows[i], labels[i] = y, label
    end
    for y = 1, math.max(height, #choices) do
      if not items[y] then
        items[y] = { text = { { (" "):rep(width), hl = "DashboardBackground" } } }
      end
    end

    function menu.mark(buf, ns, index, graphics)
      if graphics then
        return
      end
      api.nvim_buf_set_extmark(buf, ns, menu.rows[index] - 1, 0, {
        virt_text_win_col = left,
        virt_text = { { labels[index], "DashboardSelection" } },
        priority = 200,
      })
      if footer then
        footer(buf, ns, index)
      end
    end
    return items, menu, layers
  end
end
