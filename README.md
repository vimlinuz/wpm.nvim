# wpm.nvim

Live typing speed for Neovim 0.10+ in native Lua.

[Quick start](#quick-start) · [Configuration](#configuration) · [Other statuslines](#other-statuslines) · [Lua API](#lua-api) · [Troubleshooting](#troubleshooting)

## Demo

[![Neovim with live WPM, session average and best speed in Lualine](docs/demos/lualine.png)](docs/demos/lualine.mp4)

[Watch the silent demo (11 seconds, MP4)](docs/demos/lualine.mp4). The speed changes color as typing accelerates. After a 2.4-second pause, the meter hides. Typing again brings back the session average and best speed.

## Quick start

Install `vimlinuz/wpm.nvim` with your plugin manager and load it before your statusline. No other plugin is required for the [built-in statusline](#built-in-neovim-statusline).

For [Lualine](https://github.com/nvim-lualine/lualine.nvim), add `"vimlinuz/wpm.nvim"` to the Lualine spec’s `dependencies` in lazy.nvim. Add `"wpm"` to your existing `lualine_x` or start with this minimal setup.

```lua
require("lualine").setup({
  sections = { lualine_x = { "wpm", "encoding", "filetype" } },
})
```

The component starts automatically. Type in Insert mode to see it. For custom settings or standalone use, call setup once before configuring your statusline.

## Configuration

Pass one optional table to `require("wpm").setup()`. All buffers share one session. Each setup replaces the previous settings and resets the meter. Omitted switches are off unless shown otherwise.

| Option      | Type             | Default                           | Behavior                                                                                                                |
| ----------- | ---------------- | --------------------------------- | ----------------------------------------------------------------------------------------------------------------------- |
| `window_ms` | integer          | `10000`                           | Rolling window in milliseconds. Also determines the idle timeout.                                                       |
| `update_ms` | integer          | `250`                             | Milliseconds between active refresh requests and graph samples.                                                         |
| `hide_idle` | boolean          | `true`                            | Hide the whole component when the window is empty. Set to `false` to keep zero speed and enabled stats visible.         |
| `unit`      | string           | `"wpm"`                           | Use `"wpm"` (words/minute) or `"cpm"` (characters/minute) for all displayed speeds.                                     |
| `average`   | boolean          | `false`                           | Append the session average as `avg`.                                                                                    |
| `best`      | boolean          | `false`                           | Append the session peak as `best`.                                                                                      |
| `sparkline` | boolean          | `false`                           | Prefix up to eight samples, oldest first. Bars rise every 15 WPM and top out at 105 WPM. Idle refresh clears the graph. |
| `colors`    | boolean or table | `false`                           | Keep theme colors, use `true` for the built-in palette, or supply a [custom palette](#live-speed-with-session-stats).   |
| `daily`     | boolean          | `false`                           | Append [daily aggregates](#daily-statistics-and-privacy) locally. Independent of the display options.                   |
| `icon`      | string           | `nil`                             | Prefix nonempty output with this icon and one space. An empty string disables it.                                       |
| `separator` | string           | `" "`                             | Join visible groups. Use `""` for no gap.                                                                               |
| `format`    | list of strings  | [Default layout](#display-layout) | Ordered groups of literal text and fields.                                                                              |

## Display layout

All integrations share the same layout. The default is `{ "{sparkline}", "{speed} {unit}", "avg {average}", "best {best}" }`. A group disappears if any of its fields is unavailable. Keep optional fields in separate groups so a missing graph or stat also removes its label and leaves no extra separator.

For output like `⚡ 72 peak · 60 WPM · μ45`, use this setup before configuring your statusline.

```lua
require("wpm").setup({
  icon = "⚡",
  separator = " · ",
  average = true,
  best = true,
  format = { "{best} peak", "{speed} {unit}", "μ{average}" },
})
```

For a compact graph and number without a unit or labels, use this instead.

```lua
require("wpm").setup({
  sparkline = true,
  separator = "",
  format = { "{sparkline}", "{speed}" },
})
```

`{speed}` is the rounded live value and `{unit}` is WPM or CPM. Omit either independently. `{average}` and `{best}` require their respective switches and use the same unit. `{sparkline}` requires sampling to be enabled and at least one sample. An empty list hides all text. Layout changes leave measurement and color thresholds unchanged.

Use literal Unicode and single percent signs in text, icons and separators. Plain Lua returns them unchanged. The statusline adapters escape percent signs, so `%f` displays literally. Braced field names are reserved. Avoid setting a second icon on the Lualine component unless you want both.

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

The highest threshold at or below live WPM sets the foreground, even in CPM mode. Include a zero threshold and use finite nonnegative numeric WPM keys with `#RRGGBB` values. Set `colors = true` for the built-in thresholds of 0 (`#e06c75`), 40 (`#e5c07b`) and 80 (`#98c379`), or `false` (default) for theme colors. A Lualine component override such as `{ "wpm", color = { fg = "#abcdef" } }` takes precedence.

`update_ms` controls refresh requests after the first update scheduled immediately after input. It is independent of `window_ms` and leaves Neovim’s `updatetime` unchanged. Both durations accept whole milliseconds from 1 through 2147483647. Lualine may batch redraws. The first refresh after the window empties stops the timer and hides the entire component unless `hide_idle = false`. New typing restarts it.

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

The meter uses monotonic time. It counts characters younger than `window_ms` and divides by the full window even during startup. For example, 50 characters in a 10-second window give 300 CPM or 60 WPM. One word is five Unicode code points. Spaces count, combining marks can count separately and backspace never subtracts. Displayed speeds round to whole numbers.

Session average is total characters divided by five and by elapsed minutes since the first counted character, with a minimum duration of one window. The peak is the highest rolling WPM, including speeds reached between redraws. Hiding never resets either statistic. With idle hiding disabled, the average continues to decline but the stopped timer leaves its display unchanged until another redraw.

Only ordinary Insert mode counts. `InsertCharPre` skips empty input, control characters, paste mode, executing registers and visible completion menus. Replace mode is excluded. Bracketed paste and direct buffer edits normally bypass this event. Typed completion prefixes can be missed. Mappings, replayed input, unbracketed pastes and plugins simulating keys can still look like manual typing.

## Daily statistics and privacy

The plugin keeps rolling timestamps and counters in memory. It never records text, keys or filenames. With `daily = true`, the plugin appends JSON lines to `vim.fn.stdpath("state") .. "/wpm.jsonl"` on idle refresh, teardown, reconfiguration and normal exit when counts are pending. An unexpected exit can lose unflushed counts.

Each line has a local `date` string (`YYYY-MM-DD`), an integer `characters` count and numeric `best_wpm`. Multiple bursts or editors can produce several lines per date. Sum the counts and take the maximum peak per date. The rolling window can span midnight. Daily records never seed session stats. Disable daily logging and delete the file to clear history.

## Lua API

Use `local wpm = require("wpm")`. There are no plugin-specific Ex commands or key mappings.

| Function                      | Result or action                                                                                                                                                                                                             |
| ----------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `wpm.setup(opts)`             | Start a fresh session with the [settings above](#configuration).                                                                                                                                                             |
| `wpm.ensure()`                | Start with defaults only if inactive. Lualine and `heirline()` call this automatically.                                                                                                                                      |
| `wpm.stats()`                 | Return a snapshot with numeric live `wpm` and `cpm`, session `average` and `best` in WPM, total session `characters` and boolean `idle` (empty window). Before setup or after teardown, numbers are zero and `idle` is true. |
| `wpm.get()`, `wpm.provider()` | Return the same formatted plain string, empty when hidden or inactive.                                                                                                                                                       |
| `wpm.color()`                 | Return `{ fg = "#RRGGBB" }` for the current speed, including zero when hidden, or nil without a palette.                                                                                                                     |
| `wpm.statusline()`            | Return formatted text with native highlight codes when enabled and visible.                                                                                                                                                  |
| `wpm.heirline()`              | Return a component table with `provider` and `hl` callbacks.                                                                                                                                                                 |
| `wpm.teardown()`              | Stop the timer, remove autocmds, flush pending daily counts and discard the session. Safe to repeat.                                                                                                                         |

## Troubleshooting

- **Nothing appears.** Run `:set laststatus=2`, type manually in Insert mode and inspect `:lua print(vim.inspect(require("wpm").stats()))`. If the count is zero, check load order, mode and `:set paste?`. Try `hide_idle = false` to check layout before typing.
- **Colors are missing.** Enable `:set termguicolors` in a compatible terminal, remove any Lualine `color` override and use the nested expression in the native example. A plain `get()` string carries no highlighting.
- **Slow updates or delayed hiding.** Keep `update_ms` shorter than `window_ms`. Check your statusline’s refresh interval and caching. A shorter window makes speed more responsive and more variable.
- **Daily stats warning.** Run `:lua print(vim.fn.stdpath("state"))` and check that the directory exists and is writable. Pending records can retry on the next flush within the same session.

## Development

From the repository root, restore the two project skills and run checks with Nix.

`wpm-lint` runs Luacheck with LuaJIT and Neovim globals, Statix and deadnix on Nix sources, jq on both lock files and markdownlint on the README. Prettier handles Markdown wrapping and table alignment. `nix flake check` runs the same lint checks and verifies formatting.

```sh
nix develop -c skills install --frozen-lockfile -a codex
nix develop -c wpm-lint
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
