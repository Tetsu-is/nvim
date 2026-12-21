# 💤 LazyVim

A starter template for [LazyVim](https://github.com/LazyVim/LazyVim).
Refer to the [documentation](https://lazyvim.github.io/installation) to get started.

## Mario dashboard

Run `nvim` without arguments to open the dashboard. Its modules live in
`lua/config/mario/`:

- `init.lua` connects the menu to Snacks and tracks the selection. Moving
  the selection updates only the mushroom, not the artwork or lettering.
- `sprites.lua` holds the `SUPER NEOVIM BROS.` logo, hill, bush, player,
  and 16×16 ground tile. Each character is a palette entry; `.` is
  transparent. Edit `lines` for scores and `menu` for the six choices.
  Each byte in `font` describes one row of an 8×8 character.
- `scene.lua` combines sprites and lettering on a pixel grid. `layout.lua`
  maps that grid and the menu to terminal cells.
- `renderer.lua` handles redraws and the colored-block fallback.
  `graphics.lua` handles terminal image detection, upload, and placement.

On Neovim 0.13 or later, the dashboard probes the Kitty Graphics Protocol
directly, even inside a multiplexer such as Herdr. It starts with colored
blocks and regular text and switches to RGBA pixels only if the probe
succeeds within one second. In Orca, enable **Inline images**.

The dashboard composes the lettering and scenery on one grid, scales it
with nearest-neighbor sampling, and uses system zlib to send it in
non-overlapping strips. If the terminal reports no pixel size or zlib is
unavailable, the terminal scales the original grid instead. Small windows
use a compact text menu. Neither PNG files nor Chafa are needed.

Move the mushroom with `j`/`k`, the arrow keys, or Tab/Shift-Tab and press Enter:

| Key | Button | Action |
| --- | --- | --- |
| `f` | 1 FIND FILE | Search files |
| `g` | 2 FIND TEXT | Search text in files |
| `c` | 3 CONFIG | Search Neovim configuration files |
| `s` | 4 RESTORE SESSION | Restore the session for the current directory |
| `l` | 5 LAZY | Open the plugin manager |
| `q` | 6 QUIT | Quit Neovim |

If no session is available, the fourth choice displays a notice. The dashboard
also accepts `r` (recent files) and `n` (new file).

To restore the previous dashboard, run this from `~/.config/nvim` and restart Neovim.
This replaces the entire Snacks configuration, including any later edits.

```sh
cp lua/plugins/snacks.lua.pre-voxel lua/plugins/snacks.lua
```
