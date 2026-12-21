local api = vim.api
local ffi = require("ffi")
local sprites = require("config.mario_sprites")
local ns = api.nvim_create_namespace("mario_artwork")
local M = {}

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
  -- Crop the empty side margins but keep the logo and type on the same pixel grid.
  local rows = {}
  for y = 1, 184 do
    rows[y] = ("."):rep(208)
  end
  stamp(rows, sprites.logo, math.floor((#rows[1] - #sprites.logo[1]) / 2), 24)
  for _, line in ipairs(sprites.lines) do
    for _, field in ipairs(line) do
      local x, text, color = unpack(field)
      for i, char in ipairs(vim.fn.split(text, "\\zs")) do
        stamp(rows, glyph(char, color or "W"), x - 24 + (i - 1) * 8, line.y)
      end
    end
  end
  return rows
end

local panel = title()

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

-- The reference is 224 dots high. Extend the ground instead of stretching the sprites.
local function layers(width, height, box)
  local function row(y)
    return math.floor(box.height * y / 224 + 0.5)
  end
  local dots = math.floor(width / box.width * 224 * 4 / 3 + 0.5)
  local terrain = landscape(dots)
  -- Orca stores only one image per cell, even where the second image is transparent.
  local scene = {}
  local sky = ("."):rep(dots)
  local rows = math.floor((height - box.top) * 224 / box.height + 0.5)
  for y = 1, rows - #terrain do
    scene[y] = sky
  end
  vim.list_extend(scene, terrain)
  local left = math.floor((dots - #panel[1]) / 2)
  stamp(scene, panel, left, 0)

  -- The mushroom is centered at dot 52, with menu text starting at dot 64.
  local scale = width / dots
  local cols = math.floor(box.width * #sprites.logo[1] / (224 * 4 / 3) + 0.5)
  local top = math.max(2, box.top + row(24))
  return {
    marker = math.floor(math.min((left + 52) * scale - 1, (left + 64) * scale - 4)),
    scene = { pixels = scene, top = box.top, width = width, height = height - box.top },
    logo = {
      pixels = sprites.logo,
      top = top,
      left = math.floor((width - cols) / 2),
      width = cols,
      height = box.top + row(24 + #sprites.logo) - top,
    },
    terrain = { pixels = terrain, top = height - row(#terrain), left = 0, width = width, height = row(#terrain) },
  }
end

local rgba = {}
for key, color in pairs(sprites.colors) do
  rgba[key] =
    string.char(math.floor(color / 65536), math.floor(color / 256) % 256, color % 256, key == "." and 0 or 255)
end

-- Expand whole dots before upload: both kitty and Orca smooth images they stretch.
local function rasterize(pixels, width, height, top, bottom)
  local dx, dy = width / #pixels[1], #pixels / height
  local rows = {}
  local previous, line
  for y = top, bottom - 1 do
    local row = pixels[math.floor((y + 0.5) * dy) + 1]
    if row ~= previous then
      line = row:gsub("()(.)", function(x, color)
        return rgba[color]:rep(math.floor(x * dx + 0.5) - math.floor((x - 1) * dx + 0.5))
      end)
      previous = row
    end
    rows[#rows + 1] = line
  end
  return table.concat(rows)
end

ffi.cdef([[
  unsigned long compressBound(unsigned long sourceLen);
  int compress2(unsigned char *dest, unsigned long *destLen, const unsigned char *source, unsigned long sourceLen, int level);
]])

local function compress(zlib, raw)
  local len = ffi.new("unsigned long[1]", zlib.compressBound(#raw))
  local data = ffi.new("unsigned char[?]", len[0])
  local status = zlib.compress2(data, len, raw, #raw, 1)
  assert(status == 0, "Dashboard: zlib compression failed: " .. status)
  return ffi.string(data, len[0])
end

local function transmit(terminal, request, raw)
  local data = vim.base64.encode(raw)
  request.a, request.f = "t", 32
  for start = 1, #data, 4096 do
    request.data = data:sub(start, start + 4095)
    request.m = start + 4095 < #data and 1 or 0
    terminal.request(request)
    request = {}
  end
end

local function upload(terminal, scene)
  local size = terminal.size()
  local width = math.floor(scene.width * size.cell_width + 0.5)
  local height = math.floor(scene.height * size.cell_height + 0.5)
  local id = vim.fn.getpid() * 256 + 1
  local ok, zlib = pcall(ffi.load, ffi.os == "Linux" and "libz.so.1" or "z")
  if not ok then
    vim.notify_once("Dashboard: using original dots without zlib: " .. zlib, vim.log.levels.WARN)
  end
  if not ok or width == 0 or height == 0 then
    local pixels = scene.pixels
    local raw = table.concat(pixels):gsub(".", rgba)
    transmit(terminal, { i = id, s = #pixels[1], v = #pixels }, raw)
    return { { id = id, top = scene.top, rows = scene.height, pw = #pixels[1], ph = #pixels } }
  end

  -- Orca reports device pixels but stores at most 32 MB of canvas pixels.
  while vim.env.TERM_PROGRAM == "Orca" and width * height > 8000000 do
    width, height = math.ceil(width / 2), math.ceil(height / 2)
  end
  -- Split at cell boundaries to fit Orca's 8 MiB decoded limit per image.
  width = math.min(width, 10000)
  local cell_height = height / scene.height
  local limit = math.floor(8 * 1024 * 1024 / (width * 4))
  local step = math.max(1, math.floor(math.min(limit, 10000) / cell_height))
  local images = {}
  for row = 0, scene.height - 1, step do
    local rows = math.min(step, scene.height - row)
    local top = math.floor(row * cell_height + 0.5)
    local bottom = math.floor((row + rows) * cell_height + 0.5)
    local raw = rasterize(scene.pixels, width, height, top, bottom)
    transmit(terminal, { i = id, s = width, v = bottom - top, o = "z" }, compress(zlib, raw))
    images[#images + 1] = { id = id, top = scene.top + row, rows = rows, pw = width, ph = bottom - top }
    id = id + 1
  end
  return images
end

local refresh

local function sync_cursor(d)
  vim.opt.guicursor:remove("n:MarioCursor")
  if d.mario_images and api.nvim_get_current_win() == d.win then
    vim.opt.guicursor:append("n:MarioCursor")
  end
end

-- Cell rectangles (window-relative) of floating windows that would otherwise be hidden under the image.
local function overlays(d)
  local pos = api.nvim_win_get_position(d.win)
  local rects = {}
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    local cfg = api.nvim_win_get_config(win)
    if cfg.relative ~= "" and cfg.focusable ~= false then
      local p = api.nvim_win_get_position(win)
      local pad = cfg.border and 1 or 0
      rects[#rects + 1] = {
        top = p[1] - pad - pos[1],
        bottom = p[1] + api.nvim_win_get_height(win) + pad - pos[1],
        left = p[2] - pad - pos[2],
        right = p[2] + api.nvim_win_get_width(win) + pad - pos[2],
      }
    end
  end
  return rects
end

local function place(d)
  local terminal = Snacks.image.terminal
  local pos = api.nvim_win_get_position(d.win)
  local width = d.mario_layers.scene.width
  local rects = overlays(d)
  local signature = vim.inspect({ rects, pos, width })
  if d.mario_signature == signature then
    return
  end
  d.mario_signature = signature
  terminal.write("\0277")
  for _, image in ipairs(d.mario_images) do
    local count = 0
    local function flush(first, last, segments)
      for _, seg in ipairs(segments) do
        local cell_w, cell_h = image.pw / width, image.ph / image.rows
        local x0 = math.floor(seg[1] * cell_w + 0.5)
        local y0 = math.floor(first * cell_h + 0.5)
        terminal.set_cursor({ pos[1] + image.top + first + 1, pos[2] + seg[1] })
        count = count + 1
        -- Reusing placement ids replaces them in place, which avoids flicker.
        terminal.request({
          a = "p",
          i = image.id,
          p = count,
          C = 1,
          x = x0,
          y = y0,
          w = math.floor(seg[2] * cell_w + 0.5) - x0,
          h = math.floor((last + 1) * cell_h + 0.5) - y0,
          c = seg[2] - seg[1],
          r = last - first + 1,
        })
      end
    end
    local first, key, segments
    for r = 0, image.rows do
      local row, cuts = image.top + r, {}
      for _, rect in ipairs(rects) do
        if row >= rect.top and row < rect.bottom then
          cuts[#cuts + 1] = { math.max(0, rect.left), math.min(width, rect.right) }
        end
      end
      table.sort(cuts, function(a, b)
        return a[1] < b[1]
      end)
      local segs, x = {}, 0
      for _, cut in ipairs(cuts) do
        if cut[1] > x then
          segs[#segs + 1] = { x, cut[1] }
        end
        x = math.max(x, cut[2])
      end
      if x < width then
        segs[#segs + 1] = { x, width }
      end
      local k = r < image.rows and vim.inspect(segs) or nil
      if k ~= key then
        if key then
          flush(first, r - 1, segments)
        end
        first, key, segments = r, k, segs
      end
    end
    for stale = count + 1, image.placed or 0 do
      terminal.request({ a = "d", d = "i", i = image.id, p = stale })
    end
    image.placed = count
  end
  terminal.write("\0278")
end

local function hide(d)
  if d.mario_images then
    for _, image in ipairs(d.mario_images) do
      Snacks.image.terminal.request({ a = "d", d = "I", i = image.id })
    end
    d.mario_images = nil
    d.mario_signature = nil
    sync_cursor(d)
  end
  if api.nvim_buf_is_valid(d.buf) then
    api.nvim_buf_clear_namespace(d.buf, ns, 0, -1)
  end
end

local function show(d)
  if
    d.mario_images
    or not d.mario_layers
    or not d.win
    or not api.nvim_win_is_valid(d.win)
    or api.nvim_win_get_buf(d.win) ~= d.buf
  then
    return
  end
  local terminal = Snacks.image.terminal
  local scene = d.mario_layers.scene
  d.mario_images = upload(terminal, scene)
  sync_cursor(d)
  -- Keep the labels for Snacks navigation without relying on invisible text colors.
  local blank = (" "):rep(scene.width)
  for row, line in ipairs(d.lines) do
    if line:find("%S") then
      api.nvim_buf_set_extmark(d.buf, ns, row - 1, 0, {
        virt_text = { { blank, "MarioSky" } },
        virt_text_win_col = 0,
        priority = 150,
      })
    end
  end
  d.mario_mark()
  vim.cmd.redraw()
  place(d)
end

local function detect(d)
  if not (vim.tty and vim.tty.query_apc) or vim.env.TMUX or vim.env.ZELLIJ then
    return
  end
  if not (vim.env.KITTY_WINDOW_ID or vim.env.TERM == "xterm-kitty" or vim.env.TERM_PROGRAM == "Orca") then
    return
  end
  local id = vim.fn.getpid()
  vim.tty.query_apc(("\27_Ga=q,i=%d,f=32,s=1,v=1;AAAAAA==\27\\"):format(id), { timeout = 1000 }, function(resp)
    if resp ~= ("\27_Gi=%d;OK"):format(id) then
      return
    end
    vim.schedule(function()
      if not d.win or not api.nvim_win_is_valid(d.win) or api.nvim_win_get_buf(d.win) ~= d.buf then
        return
      end
      d.mario_native = true
      local function remove()
        hide(d)
      end
      d.on("Closed", remove, d.augroup)
      api.nvim_create_autocmd({ "VimSuspend", "VimLeavePre" }, { group = d.augroup, callback = remove })
      -- Snacks and lazy.nvim open/close floats asynchronously, so re-evaluate after the event loop settles.
      api.nvim_create_autocmd(
        { "WinEnter", "WinLeave", "WinNew", "WinClosed", "BufEnter", "BufWinEnter", "WinResized", "VimResume", "CmdlineEnter", "CmdlineChanged", "CmdlineLeave" },
        {
          group = d.augroup,
          callback = function()
            -- The float may still exist right after the event, so check again once it has settled.
            for _, delay in ipairs({ 10, 100 }) do
              vim.defer_fn(function()
                if d.win and api.nvim_win_is_valid(d.win) then
                  refresh(d)
                end
              end, delay)
            end
          end,
        }
      )
      api.nvim_buf_clear_namespace(d.buf, ns, 0, -1)
      show(d)
    end)
    return true
  end)
end

-- The top-left sample is the background; the other three select the glyph.
local quadrants = { " ", "▝", "▖", "▞", "▗", "▐", "▄", "▟" }

local function paint(buf, layer, groups)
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
        local name = ("MarioPixel%02x%02x"):format(fg:byte(), bg:byte())
        if not groups[name] then
          api.nvim_set_hl(0, name, { fg = sprites.colors[fg], bg = sprites.colors[bg] })
          groups[name] = true
        end
        run[#run + 1] = { quadrants[mask + 1], name }
      end
    end
    flush(layer.width)
  end
end

function refresh(d)
  if not d.win or not api.nvim_win_is_valid(d.win) or not d.mario_layers then
    return
  end
  if api.nvim_win_get_buf(d.win) ~= d.buf then
    hide(d)
  elseif d.mario_images then
    place(d)
    sync_cursor(d)
  else
    show(d)
  end
end

function M.render(d, width, height, box)
  hide(d)
  d.mario_layers = box and layers(width, height, box) or nil
  if not d.mario_layers then
    return
  end
  if not d.mario_checked then
    d.mario_checked = true
    detect(d)
  end
  if d.mario_native then
    vim.schedule(function()
      refresh(d)
    end)
  else
    local groups = {}
    paint(d.buf, d.mario_layers.logo, groups)
    paint(d.buf, d.mario_layers.terrain, groups)
  end
end

return M
