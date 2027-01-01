# wpm.nvim

Live typing speed for Neovim 0.10+ in native Lua.

## Demo

[![Neovim with live WPM, session average and best speed in Lualine](docs/demos/lualine.png)](docs/demos/lualine.mp4)

[Watch the silent demo (11 seconds, MP4)](docs/demos/lualine.mp4). The speed changes color as typing accelerates. After a 2.4-second pause, the meter hides. Typing again brings back the session average and best speed.

## Installation

Install `vimlinuz/wpm.nvim` with your plugin manager and load it before configuring [Lualine](https://github.com/nvim-lualine/lualine.nvim). For lazy.nvim, add `"vimlinuz/wpm.nvim"` to Lualine's `dependencies`.

```lua
require("lualine").setup({
  sections = { lualine_x = { "wpm", "encoding", "filetype" } },
})
```

The component starts automatically. Type in Insert mode to see it. For custom settings or standalone use, call setup once before configuring your statusline.

```lua
require("wpm").setup({
  window_ms = 10000,
  update_ms = 250,
  hide_idle = true,
  unit = "wpm", -- or "cpm"
  sparkline = false,
  colors = false,
  average = false,
  best = false,
  daily = false,
})
-- Standalone statusline example
vim.o.statusline = [[%f%=%{v:lua.require('wpm').get()}]]
```

`get()` returns formatted text. `stats()` returns numeric `wpm`, `cpm`, `characters`, `average` and `best` plus boolean `idle`. Average and best are always WPM in this API. Setup resets the session. `teardown()` stops tracking and flushes pending stats.

## Live speed with session stats

To show a line such as `60 WPM avg 45 best 72`, configure both plugins together.

```lua
require("wpm").setup({
  average = true,
  best = true,
  update_ms = 100,
  colors = { [0] = "#e06c75", [35] = "#e5c07b", [65] = "#98c379" },
})
require("lualine").setup({ sections = { lualine_x = { "wpm" } } })
```

The highest threshold at or below live WPM sets the foreground, even in CPM mode. Include a zero threshold and use nonnegative WPM keys with `#RRGGBB` values. Set `colors = true` for the built-in thresholds of 0, 40 and 80, or `false` (default) for theme colors. A Lualine component override such as `{ "wpm", color = { fg = "#abcdef" } }` takes precedence.

`update_ms` controls refresh requests after the first immediate update. It is independent of `window_ms` and leaves Neovim’s `updatetime` unchanged. Both durations accept whole milliseconds from 1 through 2147483647. Lualine may batch redraws. The first refresh after the window empties stops the timer and hides the entire component unless `hide_idle = false`. New typing restarts it.

Read `require("wpm").stats().average` and `.best` for session WPM. Idle time lowers the average even while hidden. The peak persists until teardown or setup. In CPM mode the displayed average and peak are multiplied by five.

## Other statuslines

Choose one example. All use the same meter, refresh timer and settings. Only the selected statusline plugin needs to be installed. If you already call `wpm.setup()`, merge the options there to keep the session intact.

### Heirline

```lua
local wpm = require("wpm")
wpm.setup({ colors = true, average = true, best = true })
require("heirline").setup({
  statusline = { { provider = "%f%=" }, wpm.heirline() },
})
```

Insert `wpm.heirline()` as a child in an existing layout. Avoid caching it under a parent with a restricted update event list.

### mini.statusline

```lua
local wpm = require("wpm")
wpm.setup({ colors = true, average = true, best = true })
local mini = require("mini.statusline")
mini.setup({
  content = {
    active = function()
      return mini.combine_groups({ "%f", "%=", wpm.statusline() })
    end,
  },
})
```

### Built-in Neovim statusline

```lua
require("wpm").setup({ colors = true, average = true, best = true })
vim.o.statusline = [[%f%=%{%v:lua.require('wpm').statusline()%}]]
```

The nested expression evaluates highlight codes. Both this example and mini.statusline reset highlighting to the default after the colored text. Set a fresh highlight for any following segment. Enable true color in a compatible terminal for exact RGB colors.

### Other Lua providers

```lua
local wpm = require("wpm")
wpm.setup({ colors = true, average = true, best = true })
local text = wpm.provider
local highlight = wpm.color
```

Pass these functions to the renderer. `text()` returns plain text like `get()`, including an empty string when hidden. `highlight()` returns a foreground table or nil when colors are disabled. Renderers that cache text must reevaluate it on statusline redraw. Use `wpm.statusline()` only where Neovim statusline syntax is accepted.

## How it counts

- The last full window of monotonic time is the denominator, including at startup. Five Unicode code points count as one word. Spaces count. Combining marks can count separately. Backspace never subtracts. The session spans buffers and includes pauses from the first character, with a minimum duration of one window. Best is the highest rolling WPM.
- The optional graph shows eight recent samples.
- `InsertCharPre` skips control characters, paste mode, executing registers and visible completion menus. Bracketed paste and direct buffer edits normally bypass this event. Typed completion prefixes can be missed. Mappings, replayed input, unbracketed pastes and plugins simulating keys can still look like manual typing.
- No text, keys or filenames are retained. With `daily = true`, idle and shutdown append local date, character count and peak WPM to `stdpath("state")/wpm.jsonl`. Sum counts and take the maximum peak per date across records. Delete the file to clear history.

## Development

From the repository root, restore the two project skills and run checks with Nix.

```sh
nix develop -c skills install --frozen-lockfile -a codex
nix develop -c treefmt
nix flake check
nix develop -c nvim --headless -u NONE -i NONE -l tests/meter.lua
```

Run the live test and open an isolated preview without loading personal settings.

```sh
tmp=$(mktemp -d)
git clone --depth 1 https://github.com/nvim-lualine/lualine.nvim "$tmp/lualine"
nix develop -c nvim --headless -u NONE -i NONE --cmd "set rtp^=.,$tmp/lualine" -c 'luafile tests/live.lua' -c 'lua vim.defer_fn(function() vim.cmd("cquit") end,3000)'
nix develop -c nvim -u NONE -i NONE --cmd "set rtp^=.,$tmp/lualine" -c 'lua require("wpm").setup({average=true,best=true,colors=true,update_ms=100})' -c 'lua require("lualine").setup({sections={lualine_x={"wpm"}}})' -c startinsert
```

Test the other statuslines separately using the same temporary directory.

```sh
git clone --depth 1 https://github.com/rebelot/heirline.nvim "$tmp/heirline"
git clone --depth 1 https://github.com/nvim-mini/mini.statusline "$tmp/mini"
for kind in native heirline mini; do
  WPM_TEST=$kind nix develop -c nvim --headless -u NONE -i NONE --cmd "set rtp^=.,$tmp/$kind" -c 'luafile tests/statusline.lua' -c 'lua vim.defer_fn(function() vim.cmd("cquit") end,3000)' || break
done
```
