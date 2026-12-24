# chunk

## chunk 用来做什么

这个 mod 可以用来指示当前光标所在的一个 chunk（比如 function_declaration，if_statement）等。并且提供了 textobject 方便你快速的操作这个 chunk。

## 配置项

该 mod 的默认配置如下：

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
    -- 动画相关
    duration = 200,
    delay = 300,
}
```

独有的配置项为 `use_treesitter`，`chars`，`textobject`，`max_file_size`，`error_sign`，`duration`，`delay`，`straight`

- `use_treesitter` 是用来控制是否使用 treesitter 来高亮代码块，默认为 true。
  如果该项被设置为 true，他是通过自底向上的查找树的节点，直至找到匹配的节点类型，以此获取相应的 chunk 范围的。而如果设置为 false，将使用 vim 的 `searchpair` 来查找最近的相邻大括号来推断位置（也因此导致 Python 等脚本语言无法正常使用该 mod）

- `chars` 是一个表，其中的字符用来指示用哪些字符来渲染 chunk，这个表中包含六个部分

  - `left_arrow`：顶部连接符靠近代码一端的字符（默认为 `─`）。设置 `straight = true` 时不使用此字符。
  - horizontal_line
  - vertical_line
  - left_top
  - left_bottom
  - right_arrow

  用 `:set wrap breakindent` 开启自动换行和续行缩进后，代码块中间的竖线会在续行的缩进空白处延伸，首尾的拐角和箭头不会重复。每个窗口单独判断。空间不足，或设置了 `showbreak`、`breakindentopt` 时，插件不在续行补线，以免盖住正文。

- `textobject` 默认不绑定按键。设置 `textobject = "ic"` 后，可以用 `vic` 选中当前代码块，或用 `yic` 复制。如果想让 which-key 等插件显示按键说明，也可以传入一个 Lua 表，`desc` 可省略：

  ```lua
  textobject = {
      keymap = "ic",
      desc = "选中当前代码块",
  },
  ```

  按键只在启用 `chunk` 的 buffer 中生效，已有的局部映射优先。关闭 `chunk` 或切换到被排除的文件类型时，只移除 hlchunk 自己设置的映射。

- `max_file_size` 按字节设置，默认为 1 MiB。磁盘上的文件达到这个大小时，只有该 buffer 会暂停 `chunk` 高亮和文本对象映射，其他文件不受影响。将文件缩小并保存到阈值以下后，两者会自动恢复。

- `error_sign` 默认为 `true`。启用 Tree-sitter 后，普通代码块使用 `HLChunk1`，有语法错误的代码块使用 `HLChunk2`。你可以分别指定这两种颜色：

  ```lua
  style = {
      "#806d9c", -- 紫罗兰色
      "#c21f30", -- 枫叶红色
  },
  ```

- `duration` 用来控制动画的持续时间，以毫秒为单位，默认 200 ms

- `delay` 从移动光标到动画开始间隔的时间，以毫秒为单位，默认 300 ms，设置为 0 可以取消动画效果

- `straight` 是一个布尔值，默认为 false。当设置为 true 时，chunk 将以对齐到代码块缩进层级的垂直直线渲染，省去顶部（`╭─`）和底部（`╰─>`）的弯折连接符，呈现出类似缩进参考线的简洁样式。

对于通用的配置（在 [README](../../README.zh-CN.md) 中有提到），仅有部分需要特别注意：

- `style` 可以是十六进制颜色、颜色列表或高亮配置列表。不设置时，hlchunk 会保留主题定义的 `HLChunk1` 和 `HLChunk2`，只为主题没定义的高亮组提供默认颜色。你在 `style` 中指定的颜色会覆盖主题配色，除非在对应项中加上 `default = true`。

除此之外，还可以使用这样的配置来动态的切换 chunk 的颜色，这是为了解决[这个 issue](https://github.com/shellRaining/hlchunk.nvim/issues/46)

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

下面是默认的 chunk 样式

<img width="500" alt="image" src="https://raw.githubusercontent.com/shellRaining/img/main/2302/23_hlchunk1.png">

他的配置方式为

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

<a id='chunk_gif'>你可以按照下面的配置来使你的样式看起来像是 GIF 里演示的那样</a>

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
