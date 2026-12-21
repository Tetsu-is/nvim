local api = vim.api
local layout = require("config.mario.layout")
local renderer = require("config.mario.renderer")
local selector = api.nvim_create_namespace("mario_selector")
local mushroom = { { "▟", "MarioCap" }, { "▀", "MarioStem" }, { "▙", "MarioCap" } }

local function shortcuts(d, state)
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
  if state.has_session and not actions.s then
    vim.keymap.del("n", "s", { buffer = d.buf })
  end
  state.has_session = actions.s ~= nil
  return actions
end

local function navigation(d, state, menu)
  local marker = menu.left - 5
  local function mark()
    local y = api.nvim_win_get_cursor(d.win)[1]
    state.selected = y == menu.g and "g" or "f"
    api.nvim_buf_set_extmark(d.buf, selector, y - 1, 0, {
      id = 1,
      virt_text_win_col = math.max(0, marker),
      virt_text = menu.left >= 4 and mushroom or { { "▀", "MarioStem" } },
      priority = 200,
    })
  end

  local function focus(key)
    api.nvim_win_set_cursor(d.win, { menu[key], menu.left })
    mark()
  end

  -- Re-register after Snacks' own cursor handler on each layout change.
  if state.cursor_event then
    api.nvim_del_autocmd(state.cursor_event)
  end
  state.cursor_event = api.nvim_create_autocmd("CursorMoved", { group = d.augroup, buffer = d.buf, callback = mark })
  for _, key in ipairs({ "<Left>", "<Right>", "<Tab>", "<S-Tab>" }) do
    vim.keymap.set("n", key, function()
      focus(state.selected == "g" and "f" or "g")
    end, { buffer = d.buf, nowait = true })
  end
  focus(state.selected)
  return function(column)
    marker = column
    mark()
  end
end

return function(d)
  d.mario = d.mario or { selected = "f", render = renderer.new(d) }
  local state = d.mario
  local width, height = api.nvim_win_get_width(d.win), api.nvim_win_get_height(d.win)
  d.opts.width, d.opts.row, d.opts.col = width, 0, 0
  renderer.highlights()
  local actions = shortcuts(d, state)
  local items, menu, layers = layout(width, height, Snacks.image.terminal.size(), actions)
  for _, key in ipairs({ "n", "l", "c", "q", "r", "s" }) do
    if actions[key] then
      items[#items + 1] = { hidden = true, key = key, action = actions[key] }
    end
  end

  api.nvim_create_autocmd("User", {
    group = d.augroup,
    pattern = "SnacksDashboardUpdatePost",
    once = true,
    callback = function()
      local move_marker = navigation(d, state, menu)
      state.render(layers, move_marker)
    end,
  })
  return items
end
