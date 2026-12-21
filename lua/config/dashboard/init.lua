local api = vim.api
local renderer = require("config.dashboard.renderer")
local preset_file = vim.fn.stdpath("state") .. "/dashboard-preset"
local presets = { "records", "mario", "station", "cafe" }

local function saved_preset()
  if vim.fn.filereadable(preset_file) == 1 then
    local name = vim.fn.readfile(preset_file, "", 1)[1]
    if vim.tbl_contains(presets, name) then
      return name
    end
    vim.notify("Invalid dashboard preset in " .. preset_file .. "; using records", vim.log.levels.WARN)
  end
  return presets[1]
end

local function init(d)
  local state = { preset = saved_preset(), selected = 1, render = renderer.new(d) }
  vim.keymap.set("n", "p", function()
    local name = presets[(vim.fn.index(presets, state.preset) + 1) % #presets + 1]
    if vim.fn.writefile({ name }, preset_file) ~= 0 then
      vim.notify("Could not save dashboard preset: " .. preset_file, vim.log.levels.ERROR)
      return
    end
    state.preset = name
    d:update()
  end, { buffer = d.buf, nowait = true, desc = "Switch dashboard preset" })
  if package.loaded.lazy and require("lazy").stats().startuptime == 0 then
    api.nvim_create_autocmd("User", {
      group = d.augroup,
      pattern = "LazyVimStarted",
      once = true,
      callback = function()
        if state.preset == "cafe" and d.win and api.nvim_win_is_valid(d.win) then
          d:update()
        end
      end,
    })
  end
  return state
end

local function shortcuts(d)
  local preset = d.opts.preset.keys
  local actions = {}
  for _, item in ipairs(type(preset) == "function" and preset(d) or preset) do
    actions[item.key] = item.action
  end
  actions.l = actions.l or actions.L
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
  if not actions.s then
    actions.s = function()
      vim.notify("No saved session for this directory", vim.log.levels.INFO)
    end
  end
  return actions
end

local function navigation(d, state, menu)
  local function mark()
    local y = api.nvim_win_get_cursor(d.win)[1]
    local index = vim.fn.index(menu.rows, y)
    if index == -1 then
      return
    end
    state.selected = index + 1
    state.render.select(state.selected)
  end

  local function focus(index)
    api.nvim_win_set_cursor(d.win, { menu.rows[index], menu.left })
    mark()
  end

  -- Re-register after Snacks' own cursor handler on each layout change.
  if state.cursor_event then
    api.nvim_del_autocmd(state.cursor_event)
  end
  state.cursor_event = api.nvim_create_autocmd("CursorMoved", { group = d.augroup, buffer = d.buf, callback = mark })
  for key, step in pairs({ ["<Left>"] = -1, ["<Right>"] = 1, ["<Tab>"] = 1, ["<S-Tab>"] = -1 }) do
    vim.keymap.set("n", key, function()
      focus((state.selected - 1 + step) % #menu.rows + 1)
    end, { buffer = d.buf, nowait = true })
  end
  focus(state.selected)
end

return function(d)
  d.pixel_dashboard = d.pixel_dashboard or init(d)
  local state = d.pixel_dashboard
  local layout = require("config." .. state.preset .. ".layout")
  local width, height = api.nvim_win_get_width(d.win), api.nvim_win_get_height(d.win)
  d.opts.width, d.opts.row, d.opts.col = width, 0, 0
  local actions = shortcuts(d)
  local items, menu, layers = layout(width, height, Snacks.image.terminal.size(), actions)
  for _, key in ipairs({ "n", "r" }) do
    if actions[key] then
      items[#items + 1] = { hidden = true, key = key, action = actions[key] }
    end
  end

  api.nvim_create_autocmd("User", {
    group = d.augroup,
    pattern = "SnacksDashboardUpdatePost",
    once = true,
    callback = function()
      state.render.draw(layers, menu, state.selected)
      navigation(d, state, menu)
    end,
  })
  return items
end
