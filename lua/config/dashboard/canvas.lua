local menu = require("config.dashboard.menu")

-- Seven rows of five bits, leftmost pixel first.
local font = {
  [" "] = { 0, 0, 0, 0, 0, 0, 0 },
  ["-"] = { 0, 0, 0, 31, 0, 0, 0 },
  ["/"] = { 1, 1, 2, 4, 8, 16, 16 },
  [":"] = { 0, 0, 4, 0, 0, 4, 0 },
  ["."] = { 0, 0, 0, 0, 0, 0, 4 },
  [">"] = { 0, 16, 8, 4, 8, 16, 0 },
  ["0"] = { 14, 17, 19, 21, 25, 17, 14 },
  ["1"] = { 4, 12, 4, 4, 4, 4, 14 },
  ["2"] = { 14, 17, 1, 2, 4, 8, 31 },
  ["3"] = { 30, 1, 1, 14, 1, 1, 30 },
  ["4"] = { 2, 6, 10, 18, 31, 2, 2 },
  ["5"] = { 31, 16, 16, 30, 1, 1, 30 },
  ["6"] = { 14, 16, 16, 30, 17, 17, 14 },
  ["7"] = { 31, 1, 2, 4, 8, 8, 8 },
  ["8"] = { 14, 17, 17, 14, 17, 17, 14 },
  ["9"] = { 14, 17, 17, 15, 1, 1, 14 },
  A = { 14, 17, 17, 31, 17, 17, 17 },
  B = { 30, 17, 17, 30, 17, 17, 30 },
  C = { 15, 16, 16, 16, 16, 16, 15 },
  D = { 30, 17, 17, 17, 17, 17, 30 },
  E = { 31, 16, 16, 30, 16, 16, 31 },
  F = { 31, 16, 16, 30, 16, 16, 16 },
  G = { 15, 16, 16, 23, 17, 17, 15 },
  H = { 17, 17, 17, 31, 17, 17, 17 },
  I = { 31, 4, 4, 4, 4, 4, 31 },
  K = { 17, 18, 20, 24, 20, 18, 17 },
  L = { 16, 16, 16, 16, 16, 16, 31 },
  M = { 17, 27, 21, 21, 17, 17, 17 },
  N = { 17, 25, 25, 21, 19, 19, 17 },
  O = { 14, 17, 17, 17, 17, 17, 14 },
  P = { 30, 17, 17, 30, 16, 16, 16 },
  Q = { 14, 17, 17, 17, 21, 18, 13 },
  R = { 30, 17, 17, 30, 20, 18, 17 },
  S = { 15, 16, 16, 14, 1, 1, 30 },
  T = { 31, 4, 4, 4, 4, 4, 4 },
  U = { 17, 17, 17, 17, 17, 17, 14 },
  V = { 17, 17, 17, 17, 17, 10, 4 },
  W = { 17, 17, 17, 21, 21, 21, 10 },
  X = { 17, 17, 10, 4, 10, 17, 17 },
  Y = { 17, 17, 10, 4, 4, 4, 4 },
  Z = { 31, 1, 2, 4, 8, 16, 31 },
  w = { 0, 0, 17, 17, 21, 21, 10 },
  q = { 0, 0, 15, 17, 15, 1, 1 },
}

return function(seed, background)
  local canvas = { width = 320, height = 180, colors = { ["."] = background }, blocks = {} }
  local palette, next_id = { [background] = "." }, 65
  local rows = {}
  for i = 1, canvas.height do
    rows[i] = ("."):rep(canvas.width)
  end

  -- Deterministic scenery without touching the editor's random number generator.
  function canvas.rand(n)
    seed = (seed * 16807) % 2147483647
    return math.floor(n * seed / 2147483647)
  end

  function canvas.box(x, y, w, h, color)
    local left, right = math.max(0, x), math.min(canvas.width, x + w)
    if left >= right then
      return
    end
    local key = palette[color]
    if not key then
      key = string.char(next_id)
      next_id = next_id + 1
      palette[color], canvas.colors[key] = key, color
    end
    local run = key:rep(right - left)
    for i = math.max(0, y) + 1, math.min(canvas.height, y + h) do
      rows[i] = rows[i]:sub(1, left) .. run .. rows[i]:sub(right + 1)
    end
  end

  function canvas.text(x, y, value, color, scale)
    scale = scale or 1
    for char in value:gmatch(".") do
      for v, bits in ipairs(assert(font[char], "Missing dashboard glyph: " .. char)) do
        for u = 0, 4 do
          if bit.band(bits, bit.rshift(16, u)) ~= 0 then
            canvas.box(x + u * scale, y + (v - 1) * scale, scale, scale, color)
          end
        end
      end
      x = x + 6 * scale
    end
  end

  function canvas.line(x, y, u, v, color)
    local n = math.max(1, math.abs(u - x), math.abs(v - y))
    for i = 0, n do
      canvas.box(math.floor(x + (u - x) * i / n + 0.5), math.floor(y + (v - y) * i / n + 0.5), 1, 1, color)
    end
  end

  function canvas.oval(x, y, rx, ry, color)
    for dy = -ry, ry do
      local dx = math.floor(rx * math.sqrt(1 - dy * dy / (ry * ry)) + 0.5)
      canvas.box(x - dx, y + dy, 2 * dx + 1, 1, color)
    end
  end

  function canvas.polygon(color, points)
    local first, last = canvas.height, 0
    for i = 2, #points, 2 do
      first, last = math.min(first, points[i]), math.max(last, points[i])
    end
    for y = first, last - 1 do
      local edges = {}
      for i = 1, #points, 2 do
        local j = (i + 1) % #points + 1
        local x1, y1, x2, y2 = points[i], points[i + 1], points[j], points[j + 1]
        if y >= math.min(y1, y2) and y < math.max(y1, y2) then
          edges[#edges + 1] = math.floor(x1 + (y - y1) * (x2 - x1) / (y2 - y1) + 0.5)
        end
      end
      table.sort(edges)
      for i = 1, #edges, 2 do
        canvas.box(edges[i], y, edges[i + 1] - edges[i] + 1, 1, color)
      end
    end
  end

  function canvas.city(bottom, low, range, dark, light)
    local x = 0
    while x < canvas.width do
      local w, y = 8 + canvas.rand(15), bottom - low - canvas.rand(range)
      canvas.box(x, y, w, bottom - y, dark)
      if canvas.rand(2) == 1 then
        canvas.box(x + 3, y - 4, 4, 4, dark)
      end
      for u = x + 2, x + w - 2, 4 do
        for v = y + 3, bottom - 4, 5 do
          if canvas.rand(4) == 0 then
            canvas.box(u, v, 2, 2, light)
          end
        end
      end
      x = x + w + canvas.rand(3)
    end
  end

  -- Only the artwork outside the text menu is needed for the block fallback.
  function canvas.block(x, y, width, height)
    local pixels = {}
    for i = y + 1, y + height do
      pixels[#pixels + 1] = rows[i]:sub(x + 1, x + width)
    end
    table.insert(canvas.blocks, { x = x, y = y, pixels = pixels })
  end

  function canvas.choices(draw)
    for i, item in ipairs(menu) do
      draw(i, item, false)
    end
    local base = rows
    canvas.frames = {}
    for i, item in ipairs(menu) do
      rows = { unpack(base) }
      draw(i, item, true)
      canvas.frames[i] = rows
    end
    rows = base
  end

  return canvas
end
