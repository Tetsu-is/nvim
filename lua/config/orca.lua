local M = {}

function M.copy_selection()
  local file = vim.api.nvim_buf_get_name(0)
  if file == "" then
    vim.notify("Orca: buffer has no file name", vim.log.levels.WARN)
    return
  end

  local root = vim.fs.root(0, ".git") or vim.fn.getcwd()
  local path = vim.fs.relpath(root, file) or vim.fn.fnamemodify(file, ":.")
  local anchor, cursor = vim.fn.getpos("v"), vim.fn.getpos(".")
  local lines = vim.fn.getregion(anchor, cursor, { type = vim.fn.mode() })
  local first = math.min(anchor[2], cursor[2])
  local location = path .. ":" .. first
  if #lines > 1 then
    location = location .. "-" .. (first + #lines - 1)
  end

  local code = table.concat(lines, "\n")
  local width = 3
  for ticks in code:gmatch("`+") do
    width = math.max(width, #ticks + 1)
  end
  local fence = string.rep("`", width)
  local text = table.concat({ location, fence .. vim.bo.filetype, code, fence }, "\n")

  if vim.fn.has("clipboard") == 0 then
    vim.notify("Orca: no clipboard provider", vim.log.levels.ERROR)
    return
  end
  local ok, result = pcall(vim.fn.setreg, "+", text, "v")
  if not ok or result ~= 0 then
    vim.notify("Orca: clipboard copy failed: " .. tostring(result), vim.log.levels.ERROR)
    return
  end
  vim.notify("Orca: copied " .. location)
end

return M
