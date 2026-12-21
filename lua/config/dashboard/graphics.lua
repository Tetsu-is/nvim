local api = vim.api
local ffi = require("ffi")
local terminal = Snacks.image.terminal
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

-- Expand whole dots before upload: both kitty and Orca smooth images they stretch.
local function rasterize(pixels, rgba, width, height, top, bottom)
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

-- Group adjacent terminal rows that share the same set of distinct frames.
-- A selection change can then choose a different crop without sending pixels.
local function bands(scene)
  local frames = scene.frames
  if #frames == 1 then
    return { { top = 0, rows = scene.height, sources = frames } }, scene.height
  end
  local result, total = {}, 0
  local height = #frames[1]
  for row = 0, scene.height - 1 do
    local first = math.floor(row * height / scene.height) + 1
    local last = math.ceil((row + 1) * height / scene.height)
    local seen, sources, variants = {}, {}, {}
    for i, pixels in ipairs(frames) do
      local key = table.concat(pixels, "", first, last)
      if not seen[key] then
        sources[#sources + 1] = pixels
        seen[key] = #sources
      end
      variants[i] = seen[key]
    end
    local band = result[#result]
    if not band or not vim.deep_equal(band.variants, variants) then
      band = { top = row, rows = 0, sources = sources, variants = variants }
      result[#result + 1] = band
    end
    band.rows = band.rows + 1
    total = total + #sources
  end
  return result, total
end

function M.upload(scene, colors)
  local rgba = {}
  for key, color in pairs(colors) do
    rgba[key] = string.char(
      math.floor(color / 65536),
      math.floor(color / 256) % 256,
      color % 256,
      key == scene.transparent and 0 or 255
    )
  end
  local size = terminal.size()
  local width = math.floor(scene.width * size.cell_width + 0.5)
  local height = math.floor(scene.height * size.cell_height + 0.5)
  local image = { width = scene.width, left = scene.left or 0, strips = {} }
  local id = vim.fn.getpid() * 256 + 1
  local ok, zlib = pcall(ffi.load, ffi.os == "Linux" and "libz.so.1" or "z")
  if not ok then
    vim.notify_once("Dashboard: using original dots without zlib: " .. zlib, vim.log.levels.WARN)
  end
  local scaled = ok and width > 0 and height > 0
  if not scaled then
    width, height = #scene.frames[1][1], math.max(#scene.frames[1], scene.height)
  end

  local function upload(raw, top, rows, ph, variants)
    local request = { i = id, s = width, v = #raw / (width * 4) }
    if scaled then
      request.o = "z"
      raw = compress(zlib, raw)
    end
    transmit(request, raw)
    id = id + 1
    return { id = request.i, top = top, rows = rows, pw = width, ph = ph, variants = variants }
  end

  if scene.whole_frames then
    -- Preload contiguous frames rather than cutting the artwork into menu-height bands.
    local scale = math.min(1, math.sqrt(8000000 / (#scene.frames * width * height)), 10000 / math.max(width, height))
    width, height = math.floor(width * scale), math.floor(height * scale)
    image.frames = {}
    for i, pixels in ipairs(scene.frames) do
      local raw = rasterize(pixels, rgba, width, height, 0, height)
      image.frames[i] = upload(raw, scene.top, scene.height, height)
    end
    return image
  end
  local parts, total = bands(scene)
  -- Include alternate crops in the 32 MB canvas budget, even behind a multiplexer.
  while (vim.env.TERM_PROGRAM == "Orca" or total > scene.height) and width * height * total / scene.height > 8000000 do
    width, height = math.ceil(width / 2), math.ceil(height / 2)
  end
  width = math.min(width, 10000)
  local cell_height = height / scene.height
  local limit = math.min(10000, math.floor(8 * 1024 * 1024 / (width * 4)))
  for _, part in ipairs(parts) do
    local step = math.max(1, math.floor(math.floor(limit / #part.sources) / cell_height))
    for row = part.top, part.top + part.rows - 1, step do
      local rows = math.min(step, part.top + part.rows - row)
      local top = math.floor(row * cell_height + 0.5)
      local bottom = math.floor((row + rows) * cell_height + 0.5)
      local crops = {}
      for i, pixels in ipairs(part.sources) do
        crops[i] = rasterize(pixels, rgba, width, height, top, bottom)
      end
      image.strips[#image.strips + 1] = upload(table.concat(crops), scene.top + row, rows, bottom - top, part.variants)
    end
  end
  return image
end

-- Cell rectangles relative to the dashboard window.
local function overlays(pos, dashboard)
  local rects = {}
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    local cfg = api.nvim_win_get_config(win)
    if win ~= dashboard and cfg.relative ~= "" and cfg.focusable ~= false then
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
    if row >= rect.top and row < rect.bottom and rect.left < width and rect.right > 0 then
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
          y = y0 + ((strip.variant or 1) - 1) * strip.ph,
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

function M.place(image, win, selected)
  local pos = api.nvim_win_get_position(win)
  pos[2] = pos[2] + image.left
  local rects = overlays(pos, win)
  local moved = not vim.deep_equal(image.pos, pos) or not vim.deep_equal(image.rects, rects)
  if not moved and image.selected == selected then
    return
  end
  local previous = image.selected
  image.pos, image.rects, image.selected = pos, rects, selected
  if image.frames then
    terminal.write("\0277")
    place_strip(image.frames[selected], image.width, pos, rects)
    -- Place first, then retire only the old placements, keeping their pixels cached.
    if previous and previous ~= selected then
      local old = image.frames[previous]
      terminal.request({ a = "d", d = "i", i = old.id })
      old.placed = 0
    end
    terminal.write("\0278")
    return
  end
  local placing = false
  for _, strip in ipairs(image.strips) do
    local variant = strip.variants and strip.variants[selected] or 1
    if moved or strip.variant ~= variant then
      if not placing then
        terminal.write("\0277")
        placing = true
      end
      strip.variant = variant
      place_strip(strip, image.width, pos, rects)
    end
  end
  if placing then
    terminal.write("\0278")
  end
end

function M.delete(image)
  for _, strip in ipairs(image.frames or image.strips) do
    terminal.request({ a = "d", d = "I", i = strip.id })
  end
end

return M
