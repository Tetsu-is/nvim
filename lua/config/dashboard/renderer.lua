local api = vim.api
local graphics = require("config.dashboard.graphics")
local ns = api.nvim_create_namespace("dashboard_artwork")
local selector = api.nvim_create_namespace("dashboard_selector")
local M = {}

-- The top-left sample is the background; the other three select the glyph.
local quadrants = { " ", "▝", "▖", "▞", "▗", "▐", "▄", "▟" }

local function paint(buf, layer, colors, groups)
  local pixels = layer.pixels
  local dx, dy = #pixels[1] / layer.width, #pixels / layer.height
  for y = 0, layer.height - 1 do
    local top = pixels[math.floor((y + 0.25) * dy) + 1]
    local bottom = pixels[math.floor((y + 0.75) * dy) + 1]
    local run = {}
    local function flush(x)
      if #run > 0 then
        api.nvim_buf_set_extmark(buf, ns, layer.top + y, 0, {
          virt_text_win_col = layer.left + x - #run,
          virt_text = run,
        })
        run = {}
      end
    end
    for x = 0, layer.width - 1 do
      local l, r = math.floor((x + 0.25) * dx) + 1, math.floor((x + 0.75) * dx) + 1
      local bg, tr, bl, br = top:sub(l, l), top:sub(r, r), bottom:sub(l, l), bottom:sub(r, r)
      local mask = (tr ~= bg and 1 or 0) + (bl ~= bg and 2 or 0) + (br ~= bg and 4 or 0)
      if mask == 0 and bg == "." then
        flush(x)
      else
        local fg = tr
        if bl ~= bg and (tr == bg or bl == br) then
          fg = bl
        elseif tr == bg then
          fg = br
        end
        local name = ("DashboardPixel%02x%02x"):format(fg:byte(), bg:byte())
        if not groups[name] then
          api.nvim_set_hl(0, name, { fg = colors[fg], bg = colors[bg] })
          groups[name] = true
        end
        run[#run + 1] = { quadrants[mask + 1], name }
      end
    end
    flush(layer.width)
  end
end

local function mask_labels(d, background)
  -- Keep the labels for Snacks navigation without relying on invisible text colors.
  local blank = (" "):rep(api.nvim_win_get_width(d.win))
  for row, line in ipairs(d.lines) do
    if line:find("%S") then
      api.nvim_buf_set_extmark(d.buf, ns, row - 1, 0, {
        virt_text = { { blank, background } },
        virt_text_win_col = 0,
        priority = 150,
      })
    end
  end
end

local function watch(d, hide, refresh)
  d.on("Closed", hide, d.augroup)
  api.nvim_create_autocmd({ "VimSuspend", "VimLeavePre" }, { group = d.augroup, callback = hide })
  api.nvim_create_autocmd({
    "WinEnter",
    "WinLeave",
    "WinNew",
    "WinClosed",
    "BufEnter",
    "BufWinEnter",
    "WinResized",
    "VimResume",
    "CmdlineEnter",
    "CmdlineChanged",
    "CmdlineLeave",
  }, {
    group = d.augroup,
    callback = function()
      -- Snacks and lazy.nvim floats can still be present immediately after the event.
      vim.defer_fn(refresh, 10)
      vim.defer_fn(refresh, 100)
    end,
  })
end

function M.new(d)
  local renderer = {}
  local backend = "unchecked"
  local layers, image, menu, selected

  local function sync_cursor()
    vim.opt.guicursor:remove("n:DashboardCursor")
    if image and api.nvim_get_current_win() == d.win then
      vim.opt.guicursor:append("n:DashboardCursor")
    end
  end

  local function hide()
    if image then
      graphics.delete(image)
      image = nil
      sync_cursor()
    end
    if api.nvim_buf_is_valid(d.buf) then
      api.nvim_buf_clear_namespace(d.buf, ns, 0, -1)
      api.nvim_buf_clear_namespace(d.buf, selector, 0, -1)
    end
  end

  local function mark()
    api.nvim_buf_clear_namespace(d.buf, selector, 0, -1)
    menu.mark(d.buf, selector, selected, image ~= nil)
  end

  local function refresh()
    if not layers or not d.win or not api.nvim_win_is_valid(d.win) then
      return
    end
    if api.nvim_win_get_buf(d.win) ~= d.buf then
      hide()
      return
    end
    local first_placement = not image
    image = image or graphics.upload(layers.scene, layers.colors)
    sync_cursor()
    if first_placement then
      mask_labels(d, layers.background)
      mark()
      vim.cmd.redraw()
    end
    graphics.place(image, d.win, selected)
  end

  local function enable_graphics()
    if not d.win or not api.nvim_win_is_valid(d.win) or api.nvim_win_get_buf(d.win) ~= d.buf then
      return
    end
    backend = "graphics"
    watch(d, hide, refresh)
    api.nvim_buf_clear_namespace(d.buf, ns, 0, -1)
    refresh()
  end

  function renderer.select(index)
    if index == selected then
      return
    end
    selected = index
    mark()
    if image then
      graphics.place(image, d.win, selected)
    end
  end

  function renderer.draw(next_layers, next_menu, index)
    hide()
    layers, menu, selected = next_layers, next_menu, index
    mark()
    if not layers then
      return
    end
    api.nvim_set_hl(0, "DashboardCursor", { bg = layers.colors["."], blend = 100 })
    if backend == "unchecked" then
      backend = "blocks"
      graphics.detect(enable_graphics)
    end
    if backend == "graphics" then
      vim.schedule(refresh)
    else
      local groups = {}
      for _, block in ipairs(layers.blocks) do
        paint(d.buf, block, layers.colors, groups)
      end
    end
  end
  return renderer
end

return M
