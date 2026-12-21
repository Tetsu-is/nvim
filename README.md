# 💤 LazyVim

A starter template for [LazyVim](https://github.com/LazyVim/LazyVim).
Refer to the [documentation](https://lazyvim.github.io/installation) to get started.

## Mario dashboard

Run `nvim` without arguments to open the dashboard. The `SUPER NEOVIM BROS.`
logo, hill, bush, player, and 16×16 ground tile are editable pixel grids in
`lua/config/mario_sprites.lua`. Each character is a palette entry; `.` is
transparent. `lua/config/mario_art.lua` lays out the sprites and repeats
the ground across the window. Scores and menu labels use the `lines` table
and an 8×8 bitmap font sampled from the supplied screenshot. Each byte in
`font` describes one row of a character. Moving the selection updates only
the mushroom, not the artwork or lettering.

On Neovim 0.13 or later, kitty and Orca can display RGBA pixels. In Orca,
enable **Inline images**. The dashboard composes the lettering and scenery
on one grid, scales it with nearest-neighbor sampling, and uses system zlib
to send it in non-overlapping strips. If the terminal reports no pixel size
or zlib is unavailable, the terminal scales the original grid instead.
Other terminals use colored blocks and regular text. Small windows use a
compact text menu. Neither PNG files nor Chafa are needed.

Move the mushroom with `j`/`k`, the arrow keys, or Tab and press Enter:

| Key | Button | Action |
| --- | --- | --- |
| `f` | 1 FIND FILE | Search files |
| `g` | 2 FIND TEXT | Search text in files |

The dashboard also accepts `r` (recent files), `n` (new file), `c` (configuration
files), `l` (Lazy), and `q` (quit). When a session is available, `s` restores it.

To restore the previous dashboard, run this from `~/.config/nvim` and restart Neovim.
This replaces the entire Snacks configuration, including any later edits.

```sh
cp lua/plugins/snacks.lua.pre-voxel lua/plugins/snacks.lua
```
