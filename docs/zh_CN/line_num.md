# line_num

## line_num 用来做什么

其实他和 chunk 的功能相同，只是可能有些人不喜欢 chunk，偏好高亮行号的形式，因此有了这个 mod

## 配置项

该 mod 的默认配置如下：

```lua
local default_conf = {
    style = { { fg = "#806d9c", default = true } },
    priority = 10,
    use_treesitter = false,
}
```

独有的配置项为 `use_treesitter`，用法和 chunk 的该项一样，详情见 [chunk](./chunk.md)

不设置 `style` 时，行号使用主题定义的 `HLLineNum1`。如果主题没有定义这个高亮组，则使用 `#806d9c`。你也可以将 `style` 设为十六进制颜色来覆盖主题配色。

开启 `cursorline`，并让 `cursorlineopt` 包含 `number` 或设为 `both`，当前行号就会沿用 Neovim 的 `CursorLineNr` 高亮，代码块内的其他行号仍使用 `line_num` 的样式。多个窗口显示同一个 buffer 时，高亮跟随当前活动窗口。

## example

下面是默认的 line_num 样式

<img width="500" alt="image" src="https://raw.githubusercontent.com/shellRaining/img/main/2302/25_hlchunk3.png">

```lua
line_num = {
    style = "#806d9c",
},
```

未来还会添加更多有意思的样式…… 如果你有好的想法，非常欢迎来提建议 😊
