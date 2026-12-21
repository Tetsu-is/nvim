local api = vim.api
local ffi = require("ffi")
local terminal = Snacks.image.terminal
local sprites = require("config.mario.sprites")
local M = {}

function M.detect(on_supported)
  if not (vim.tty and vim.tty.query_apc) then
    return
  end
  local id = vim.fn.getpid()
  -- Probe the same transport as image uploads, including any multiplexer wrapping.
  local query = ("\27_Ga=q,i=%d,f=32,s=1,v=1;AAAAAA==\27\\"):format(id)
  vim.tty.query_apc(terminal.transform and terminal.transform(query) or query, { timeout = 1000 }, function(resp)
    if resp == ("\27_Gi=%d;OK"):format(id) then
      vim.schedule(on_supported)
      return true
    end
  end)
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

local function transmit(request, raw)
  local data = vim.base64.encode(raw)
  request.a, request.f = "t", 32
  for start = 1, #data, 4096 do
    request.data = data:sub(start, start + 4095)
    request.m = start + 4095 < #data and 1 or 0
    terminal.request(request)
    request = {}
  end
end

function M.upload(scene)
  local size = terminal.size()
  local width = math.floor(scene.width * size.cell_width + 0.5)
  local height = math.floor(scene.height * size.cell_height + 0.5)
  local image = { width = scene.width, strips = {} }
  local id = vim.fn.getpid() * 256 + 1
  local ok, zlib = pcall(ffi.load, ffi.os == "Linux" and "libz.so.1" or "z")
  if not ok then
    vim.notify_once("Dashboard: using original dots without zlib: " .. zlib, vim.log.levels.WARN)
  end
  if not ok or width == 0 or height == 0 then
    local pixels = scene.pixels
    local raw = table.concat(pixels):gsub(".", rgba)
    transmit({ i = id, s = #pixels[1], v = #pixels }, raw)
    image.strips[1] = { id = id, top = scene.top, rows = scene.height, pw = #pixels[1], ph = #pixels }
    return image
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
  for row = 0, scene.height - 1, step do
    local rows = math.min(step, scene.height - row)
    local top = math.floor(row * cell_height + 0.5)
    local bottom = math.floor((row + rows) * cell_height + 0.5)
    local raw = rasterize(scene.pixels, width, height, top, bottom)
    transmit({ i = id, s = width, v = bottom - top, o = "z" }, compress(zlib, raw))
    image.strips[#image.strips + 1] = { id = id, top = scene.top + row, rows = rows, pw = width, ph = bottom - top }
    id = id + 1
  end
  return image
end

-- Cell rectangles relative to the dashboard window.
local function overlays(pos)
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

local function visible_segments(row, width, rects)
  local cuts = {}
  for _, rect in ipairs(rects) do
    if row >= rect.top and row < rect.bottom then
      cuts[#cuts + 1] = { math.max(0, rect.left), math.min(width, rect.right) }
    end
  end
  table.sort(cuts, function(a, b)
    return a[1] < b[1]
  end)
  local segments, x = {}, 0
  for _, cut in ipairs(cuts) do
    if cut[1] > x then
      segments[#segments + 1] = { x, cut[1] }
    end
    x = math.max(x, cut[2])
  end
  if x < width then
    segments[#segments + 1] = { x, width }
  end
  return segments
end

local function place_strip(strip, width, pos, rects)
  local cell_w, cell_h = strip.pw / width, strip.ph / strip.rows
  local first, segments, count = 0, {}, 0
  -- Merge consecutive rows with the same visible spans into one placement per span.
  for row = 0, strip.rows do
    local spans = row < strip.rows and visible_segments(strip.top + row, width, rects) or {}
    if not vim.deep_equal(segments, spans) then
      for _, seg in ipairs(segments) do
        local x0 = math.floor(seg[1] * cell_w + 0.5)
        local y0 = math.floor(first * cell_h + 0.5)
        terminal.set_cursor({ pos[1] + strip.top + first + 1, pos[2] + seg[1] })
        count = count + 1
        -- Reusing placement ids replaces them in place, which avoids flicker.
        terminal.request({
          a = "p",
          i = strip.id,
          p = count,
          C = 1,
          x = x0,
          y = y0,
          w = math.floor(seg[2] * cell_w + 0.5) - x0,
          h = math.floor(row * cell_h + 0.5) - y0,
          c = seg[2] - seg[1],
          r = row - first,
        })
      end
      first, segments = row, spans
    end
  end
  for stale = count + 1, strip.placed or 0 do
    terminal.request({ a = "d", d = "i", i = strip.id, p = stale })
  end
  strip.placed = count
end

function M.place(image, win)
  local pos = api.nvim_win_get_position(win)
  local rects = overlays(pos)
  if vim.deep_equal(image.pos, pos) and vim.deep_equal(image.rects, rects) then
    return
  end
  image.pos, image.rects = pos, rects
  terminal.write("\0277")
  for _, strip in ipairs(image.strips) do
    place_strip(strip, image.width, pos, rects)
  end
  terminal.write("\0278")
end

function M.delete(image)
  for _, strip in ipairs(image.strips) do
    terminal.request({ a = "d", d = "I", i = strip.id })
  end
end

return M
