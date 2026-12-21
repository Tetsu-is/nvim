local api = vim.api
local art = require("config.mario_art")
local sprites = require("config.mario_sprites")
local colors = sprites.colors
local selector = api.nvim_create_namespace("mario_selector")

local function frame(width, height)
  local size = Snacks.image.terminal.size()
  local ratio = 2
  if size.cell_width > 0 and size.cell_height > 0 then
    ratio = size.cell_height / size.cell_width
  end
  local cols = math.min(width, math.floor(height * ratio * 4 / 3 + 0.5))
  local rows = math.min(height, math.floor(width / ratio * 3 / 4 + 0.5))
  return {
    width = cols,
    height = rows,
    top = math.ceil((height - rows) / 2),
  }
end

local function shortcuts(d)
  local preset = d.opts.preset.keys
  local actions = {}
  for _, item in ipairs(type(preset) == "function" and preset(d) or preset) do
    actions[item.key] = item.action
  end
  local session = Snacks.dashboard.sections.session({})
  if session then
    local persistence = require("persistence")
    if
      vim.fn.filereadable(persistence.current()) == 1
      or vim.fn.filereadable(persistence.current({ branch = false })) == 1
    then
      actions.s = session.action
    end
  end
  local extra = actions.s and "s" or "g"
  if d.mario_extra and d.mario_extra ~= extra then
    vim.keymap.del("n", d.mario_extra, { buffer = d.buf })
  end
  d.mario_extra = extra
  return actions
end

local function layout(d, width, height, box, compact)
  local actions = shortcuts(d)
  local items, rows = {}, {}
  local highlights = { R = "MarioCap", P = "MarioCopyright" }
  local menu_left
  local function row(y)
    return box.top + math.floor(box.height * y / 224) + 1
  end
  local function place(y, fields, key)
    local text, col = {}, 0
    for _, field in ipairs(fields) do
      local x, value, color = unpack(field)
      if compact then
        value = value:sub(1, math.max(1, width - (key and 2 or 0)))
      end
      local len = api.nvim_strwidth(value)
      local center = width / 2
      if not compact then
        center = center + (x + len * 4 - 128) * box.width / (224 * 4 / 3)
      end
      local left = math.max(col, math.floor(center - len / 2))
      if key then
        menu_left = left
      end
      text[#text + 1] = { (" "):rep(left - col), hl = "MarioSky" }
      text[#text + 1] = { value, hl = compact and not key and "MarioBrick" or highlights[color] or "MarioSky" }
      col = left + len
    end
    text[#text + 1] = { (" "):rep(width - col), hl = "MarioSky" }
    items[y] = { text = text, key = key, action = actions[key] }
    if key then
      rows[key] = y
    end
  end

  local hud_bottom = math.max(2, math.min(row(20), row(24) - 1))
  for _, line in ipairs(sprites.lines) do
    if compact then
      if line.key then
        place(math.max(1, math.floor(height / 2)) + (line.key == "r" and 1 or 0), line, line.key)
      end
    else
      local y = row(line.y + 3.5)
      if line.y == 8 then
        y = math.min(y, hud_bottom - 1)
      elseif line.y == 16 then
        y = hud_bottom
      elseif line.y == 112 then
        y = math.max(y, box.top + math.ceil(box.height / 2) + 1)
      elseif line.key == "r" then
        y = math.max(y, rows.f + 1)
      end
      place(y, line, line.key)
    end
  end
  for y = 1, math.max(height, 2) do
    if not items[y] then
      items[y] = { text = { { (" "):rep(width), hl = "MarioSky" } } }
    end
  end
  if compact and rows.f >= 4 then
    for i, text in ipairs({ "  SUPER  ", " MARIO BROS. " }) do
      place(rows.f - 4 + i, { { 0, text } })
    end
  end
  for _, key in ipairs({ "n", "l", "c", "q", d.mario_extra }) do
    items[#items + 1] = { hidden = true, key = key, action = actions[key] }
  end
  return items, menu_left, rows.f, rows.r
end

local function navigation(d, left, first, second)
  local mushroom = { { "▟", "MarioCap" }, { "▀", "MarioStem" }, { "▙", "MarioCap" } }
  local function mark()
    local y = api.nvim_win_get_cursor(d.win)[1]
    d.second_selected = y == second
    local marker = d.mario_images and d.mario_layers.marker or left - 5
    api.nvim_buf_set_extmark(d.buf, selector, y - 1, 0, {
      id = 1,
      virt_text_win_col = math.max(0, marker),
      virt_text = left >= 4 and mushroom or { { "▀", "MarioStem" } },
      priority = 200,
    })
  end
  d.mario_mark = mark
  local function focus(y)
    api.nvim_win_set_cursor(d.win, { y, left })
    mark()
  end
  api.nvim_clear_autocmds({ group = d.augroup, event = "CursorMoved", buffer = d.buf })
  api.nvim_create_autocmd("CursorMoved", { group = d.augroup, buffer = d.buf, callback = mark })
  for _, key in ipairs({ "<Left>", "<Right>", "<Tab>", "<S-Tab>" }) do
    vim.keymap.set("n", key, function()
      focus(d.second_selected and first or second)
    end, { buffer = d.buf, nowait = true })
  end
  focus(d.second_selected and second or first)
end

return function(d)
  local width, height = api.nvim_win_get_width(d.win), api.nvim_win_get_height(d.win)
  local box = frame(width, height)
  local compact = width < 32 or height < 16 or box.height < 12
  d.opts.width, d.opts.row, d.opts.col = width, 0, 0
  api.nvim_set_hl(0, "MarioSky", { fg = colors.W, bg = colors["."], bold = true })
  api.nvim_set_hl(0, "MarioCursor", { bg = colors["."], blend = 100 })
  api.nvim_set_hl(0, "MarioBrick", { fg = colors.P, bg = colors.R, bold = true })
  api.nvim_set_hl(0, "MarioCopyright", { fg = colors.P, bg = colors["."], bold = true })
  api.nvim_set_hl(0, "MarioCap", { fg = colors.R, bg = colors["."] })
  api.nvim_set_hl(0, "MarioStem", { fg = colors.R, bg = colors.P })
  local items, left, first, second = layout(d, width, height, box, compact)
  api.nvim_create_autocmd("User", {
    group = d.augroup,
    pattern = "SnacksDashboardUpdatePost",
    once = true,
    callback = function()
      art.render(d, width, height, not compact and box or nil)
      navigation(d, left, first, second)
    end,
  })
  return items
end
