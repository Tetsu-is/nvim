local function has_pattern(root, glob, pat)
  for _, file in ipairs(vim.fn.globpath(root, glob, true, true)) do
    local fd = assert(io.open(file, "rb"))
    local head = fd:read(16384) or ""
    fd:close()
    if head:find(pat) then
      return true
    end
  end
  return false
end

local function is_no_std_project(root)
  if not root then
    return false
  end
  for _, glob in ipairs({ "src/*.rs", "src/**/*.rs", ".cargo/config*" }) do
    local pat = glob:match("%.cargo") and "build%-std" or "#!%[no_std%]"
    if has_pattern(root, glob, pat) then
      return true
    end
  end
  return false
end

return {
  {
    "mrcjkb/rustaceanvim",
    opts = {
      server = {
        -- rustaceanvim's default root detection returns nil for files that
        -- don't exist yet, so fall back to the parent directory for new files.
        root_dir = function(filename, default)
          if vim.uv.fs_stat(filename) then
            return default(filename)
          end
          return default(vim.fs.dirname(filename))
        end,
        settings = function(project_root, default_settings)
          local ra = require("rustaceanvim.config.server").load_rust_analyzer_settings(project_root, {
            default_settings = default_settings or { ["rust-analyzer"] = {} },
          })
          if is_no_std_project(project_root) then
            local check = ra["rust-analyzer"].check or {}
            check.allTargets = false
            ra["rust-analyzer"].check = check
          end
          local imports = ra["rust-analyzer"].imports or {}
          imports.granularity = { group = "item" }
          ra["rust-analyzer"].imports = imports
          -- ra["rust-analyzer"].completion = { callable = { snippets = "fill_arguments" } }
          return ra
        end,
      },
    },
  },
}
