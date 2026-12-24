# how to configure chunk mod

## what can chunk do

This mod can be used to indicate the current cursor's chunk (such as function_declaration, if_statement, etc.). It also provides textobject to quickly operate on this chunk.

## Configurable items

The default configuration of this mod is as follows:

```lua
local default_conf = {
    priority = 15,
    style = {
        { fg = "#806d9c", default = true },
        { fg = "#c21f30", default = true },
    },
    use_treesitter = true,
    chars = {
        left_arrow = "─",
        horizontal_line = "─",
        vertical_line = "│",
        left_top = "╭",
        left_bottom = "╰",
        right_arrow = ">",
    },
    textobject = "",
    max_file_size = 1024 * 1024,
    error_sign = true,
    straight = false,
    -- animation related
    duration = 200,
    delay = 300,
}
```

The unique configuration options are `use_treesitter`, `chars`, `textobject`, `max_file_size`, `error_sign`, `duration`, `delay` and `straight`

- `use_treesitter` is used to control whether to use treesitter to highlight code blocks. The default is true.
  If this field is set to true, it finds the matching node type by searching the tree nodes from bottom to top to obtain the corresponding chunk range. If set to false, it will use Vim's `searchpair` to find the nearest braces to infer the position (which is why it cannot be used normally in scripting languages like Python). And after `v1.2.1`, it's no longer recommended to use `treesitter` to get indent.

- `chars` is a table, where the characters in it are used to render the chunk. This table contains six parts:

  - `left_arrow`: the last character of the top connector, next to the code (default: `─`). It is not used when `straight = true`.
  - horizontal_line
  - vertical_line
  - left_top
  - left_bottom
  - right_arrow

  With `:set wrap breakindent`, the vertical guide can continue on wrapped lines inside the block. It only uses space reserved for indentation in that window. Corners and arrows never repeat. If there isn't enough room, or if you customize `showbreak` or `breakindentopt`, hlchunk leaves the continuation alone.

- `textobject` is disabled by default. Set `textobject = "ic"` to select a chunk with `vic` or yank it with `yic`. To add a description for tools such as which-key, use a table with `keymap` and an optional `desc`:

  ```lua
  textobject = {
      keymap = "ic",
      desc = "inner chunk",
  },
  ```

  The mapping is buffer-local and only active in buffers where `chunk` is enabled. Existing buffer-local mappings take precedence. Disabling `chunk` or switching to an excluded filetype removes only hlchunk's mappings.

- `max_file_size` is a byte limit (default: 1 MiB). If a file on disk reaches this size, hlchunk skips `chunk` highlighting and its text object only in that buffer. Other files keep working. Saving the file below the limit restores both.

- `error_sign` defaults to `true`. With Tree-sitter enabled, chunks with syntax errors use `HLChunk2` instead of `HLChunk1`. To set both colors yourself:

  ```lua
  style = {
      "#806d9c", -- Violet
      "#c21f30", -- maple red
  },
  ```

- `duration` is a number, with a default of `200` ms. It is used to control the duration of the animation.

- `delay` is a number, with a default of `300` ms. It is used to control the delay of the animation. If set to `0`, animation will be removed.

- `straight` is a boolean value, which is false by default. When set to true, the chunk is rendered as a straight vertical line aligned to the block's indentation level, without the curved top (`╭─`) and bottom (`╰─>`) connectors. This gives a simpler, indent-guide-like appearance.

For the general configurations (mentioned in the [README](../../README.md)), only a few need special attention:

- `style` accepts a hex color, a list of colors, or a list of highlight definitions. If you omit it, hlchunk keeps `HLChunk1` and `HLChunk2` from your colorscheme and supplies a default for each missing group. A color you set in `style` overrides the colorscheme unless you include `default = true` in that entry.

In addition, you can use the following configuration to dynamically switch the color of the chunk, which is to solve this [issue](https://github.com/shellRaining/hlchunk.nvim/issues/46):

```lua
local cb = function()
    if vim.g.colors_name == "tokyonight" then
        return "#806d9c"
    else
        return "#00ffff"
    end
end
chunk = {
    style = {
        { fg = cb },
        { fg = "#f35336" },
    },
},
```

## example

The following is the default chunk style, Its configuration is:

```lua
chunk = {
    chars = {
        left_arrow = "─",
        horizontal_line = "─",
        vertical_line = "│",
        left_top = "╭",
        left_bottom = "╰",
        right_arrow = ">",
    },
    style = "#806d9c",
},
```

<a id='chunk_gif'>You can use the following configuration to make your style look like the one demonstrated in the GIF below</a>

<img width="500" alt="image" src="https://raw.githubusercontent.com/shellRaining/img/main/2303/08_hlchunk8.gif">

```lua
chunk = {
    chars = {
        left_arrow = "─",
        horizontal_line = "─",
        vertical_line = "│",
        left_top = "┌",
        left_bottom = "└",
        right_arrow = "─",
    },
    style = "#00ffff",
},
```
