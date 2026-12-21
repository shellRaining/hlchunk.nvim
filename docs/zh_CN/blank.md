# blank

## blank 可以用来做什么

`blank` 用字符或背景色填充行首缩进，每层可以设置不同的样式。比如 `shiftwidth = 4` 时，6 个空格中前 4 列使用第一层样式，后 2 列使用第二层样式。如果同时启用 `indent`，缩进线默认显示在填充字符上方。

## 配置项

由于继承自 indent，他们的配置几乎相似和通用。blank mod 的默认配置如下：

```lua
local default_conf = {
    priority = 9,
    chars = { "․" },
}
```

`chars` 中的字符按缩进层级循环使用。即使只用一个字符，也要写成列表，比如 `chars = { "·" }`。Tab 按实际显示宽度填充。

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

`blank` 的 `style` 配置方式与 [indent](./indent.md) 相同。不设置 `style` 时，优先使用主题定义的 `HLBlank1`，否则跟随当前主题的 `Whitespace`。

## example

下面是默认的 blank 样式

<img width="500" alt="image" src="https://raw.githubusercontent.com/shellRaining/img/main/2303/12_hlblank_default.png">

```lua
blank = {
    enable = true,
    chars = {
        "․",
    },
},
```

你也可以将空格设置的像是彩虹一般 🌈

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

你也可以设置多种字符类型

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

最后，他还可以设置背景颜色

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
