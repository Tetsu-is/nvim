# 💤 LazyVim

A starter template for [LazyVim](https://github.com/LazyVim/LazyVim).
Refer to the [documentation](https://lazyvim.github.io/installation) to get started.

## Dashboard presets

Run `nvim` without arguments or press `<leader>D` to open the dashboard.
Press **`p`** on the dashboard to cycle through these presets in order:

| Preset | Menu |
| --- | --- |
| Neovim Records (default) | Six tracks on the `NIGHT BUILD` album |
| Super Neovim Bros. | Numbered choices with a mushroom cursor |
| Neovim Station | A late-night departure board with a fixed timetable ending at 00:01 |
| Cafe `:wq` | An order slip showing lazy.nvim's measured startup time as the total |

Switching keeps the current menu selection. The preset is saved in
`stdpath("state")/dashboard-preset` for the next launch.

Use `j`/`k`, the arrow keys, or Tab/Shift-Tab and press Enter, or use a shortcut:

| Key | Track | Mario | Action |
| --- | --- | --- | --- |
| `f` | A1 | 1 | Find files |
| `g` | A2 | 2 | Find text |
| `c` | A3 | 3 | Search Neovim configuration files |
| `s` | B1 | 4 | Restore the session for the current directory |
| `l` | B2 | 5 | Open the plugin manager |
| `q` | B3 | 6 | Quit Neovim |

If no session is available, the fourth choice displays a notice. The dashboard
also accepts `r` (recent files) and `n` (new file).

### Rendering

- `lua/config/dashboard/` handles Snacks integration, the shared actions in
  `menu.lua`, terminal graphics, and the colored-block fallback.
- `lua/config/records/`, `lua/config/station/`, and `lua/config/cafe/`
  share the 320×180 canvas and 5×7 font in `dashboard/canvas.lua` and the
  responsive layout in `dashboard/panel.lua`. Moving between choices selects
  preloaded image regions without uploading the artwork again.
- `lua/config/mario/` holds the original sprites, 8×8 font and layout.
  Moving the selection updates only the mushroom.

On Neovim 0.13 or later, the dashboard probes the Kitty Graphics Protocol
directly, even inside a multiplexer such as Herdr. It starts with colored
blocks and regular text and switches to RGBA pixels only if the probe
succeeds within one second. In Orca, enable **Inline images**.

The dashboard composes the lettering and scenery on one grid, scales it
with nearest-neighbor sampling, and uses system zlib for transfer.
Records displays each selection as one continuous image so the menu
boundaries cannot cut across the sleeve. If the terminal reports no pixel size or zlib is
unavailable, the terminal scales the original grid instead. Small windows
use a compact text menu. Neither PNG files nor Chafa are needed.

To restore the pre-preset Snacks dashboard, run this from `~/.config/nvim` and restart Neovim.
This replaces the entire Snacks configuration, including any later edits.

```sh
cp lua/plugins/snacks.lua.pre-voxel lua/plugins/snacks.lua
```
