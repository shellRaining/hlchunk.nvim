# blank

## what blank be used for

`blank` fills the indentation before the first character of code. Each indentation level can have its own character and background color. With `shiftwidth = 4`, six spaces use four cells of the first style and two of the second. If `indent` is also enabled, its guides appear on top by default.

## config

Since it inherits from indent, their configurations are almost similar and universal. The default configuration of the blank mod is as follows:

```lua
local default_conf = {
    priority = 9,
    chars = { "․" },
}
```

`chars` is a list of characters that cycle by indentation level. Use a list even for one character, e.g. `chars = { "·" }`. Tabs use their display width.

```lua
chars = {
    " ",
    "․",
    "⁚",
    "⁖",
    "⁘",
    "⁙",
},
```

`blank` accepts the same `style` options as [indent](./indent.md). If you omit `style`, it uses your colorscheme's `HLBlank1` or falls back to `Whitespace`.

## example

Here is the default blank style:

<img width="500" alt="image" src="https://raw.githubusercontent.com/shellRaining/img/main/2303/12_hlblank_default.png">

```lua
blank = {
    enable = true,
    chars = {
        "․",
    },
},
```

You can also set the spaces to be like a rainbow 🌈

![screenshot](https://github.com/shellRaining/hlchunk.nvim/assets/55068959/8c9cb644-cf1e-4fc9-adb8-33e12a4c7401)

```lua
blank = {
    enable = true,
    chars = {
        " ",
    },
    style = {
        { bg = "#434437" },
        { bg = "#2f4440" },
        { bg = "#433054" },
        { bg = "#284251" },
    },
},
```

<img width="500" alt="image" src="https://raw.githubusercontent.com/shellRaining/img/main/2303/07_hlchunk7.png">

```lua
indent = {
    chars = {
        "․",
    },
    style = {
        { vim.fn.synIDattr(vim.fn.synIDtrans(vim.fn.hlID("Whitespace")), "fg", "gui"), "" },
        "#806d9c",
        "#c06f98",
    },
}
```

You can also set multiple character types.

<img width="500" alt="image" src="https://raw.githubusercontent.com/shellRaining/img/main/2303/08_hlblank1.png">

```lua
indent = {
    chars = {
            "․",
            "⁚",
            "⁖",
            "⁘",
            "⁙",
    },
    style = {
        "#666666",
        "#555555",
        "#444444",
    },
}
```

Finally, it can also set background colors.

<img width='500' src='https://raw.githubusercontent.com/shellRaining/img/main/2303/11_hlblank2.png'>

```lua
blank = {
    enable = true,
    chars = {
        " ",
    },
    style = {
        { bg = vim.fn.synIDattr(vim.fn.synIDtrans(vim.fn.hlID("cursorline")), "bg", "gui") },
        { bg = "", fg = "" },
    },
}
```
