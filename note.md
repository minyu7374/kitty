# 一些重要功能的记录

## Sample kitty.conf

```bash
kitty +runpy 'from kitty.config import *; print(commented_out_default_config())'
```

## Transfer files

> https://sw.kovidgoyal.net/kitty/kittens/transfer/

下载
```bash
<local computer>  $ kitten ssh my-remote-computer
<remote computer> $ kitten transfer some-file /path/on/local/computer
```

上传
```bash
<local computer>  $ kitten ssh my-remote-computer
<remote computer> $ kitten transfer --direction=upload /path/on/local/computer remote-file
```
多个文件/文件夹
```bash
kitten transfer file1 file2 /path/to/dir/
kitten transfer dir1 /path/to/dir/
```

## 屏幕文字和链接快捷键

按下快捷键后，输入屏幕上显示的编号选择目标，按 `Esc` 取消。表中的 `→` 表示松开前一组键后再按下一键。

| 操作 | 本项目 | Kitty 默认键 | 适用示例 |
| --- | --- | --- | --- |
| 打开网址 | `Ctrl+Alt+U` | `Ctrl+Shift+E` | `https://example.org` |
| 打开终端超链接的实际目标 | `Ctrl+Alt+H` | `Ctrl+Shift+P → Y` | Codex CLI 中只显示为 `AGENTS.md` 的链接 |
| 按文件打开规则打开路径 | `Ctrl+Alt+O` | `Ctrl+Shift+P → Shift+F` | `~/.config/kitty/kitty.conf` |
| 把路径插入当前输入位置 | `Ctrl+Alt+I` | `Ctrl+Shift+P → F` | 输入 `cat ` 后选择文件名 |
| 用编辑器打开文件并跳到行号 | `Ctrl+Alt+N` | `Ctrl+Shift+P → N` | `kitty.conf:2478` |

`Ctrl+Alt+H` 只选择终端程序标记的超链接，按链接的实际目标打开，不展开 `~/`。屏幕上只有路径文本时用 `Ctrl+Alt+O`，它会展开 `~/`，并按 Kitty 的 `last_reported` 规则解析相对路径，优先使用本地 shell 最近上报的目录。默认的 `Ctrl+Shift+P → Shift+F` 保留 Kitty 原生行为。

用鼠标打开超链接时，按 `Ctrl+Shift+左键` 可让 Kitty 接管点击。若 `file://` 链接中的主机名与本机名仅大小写不同，按本地文件打开。其他主机仍由 Kitty 处理。

点击 `ll` 列出的 Markdown 或 HTML 链接时，Kitty 用系统默认应用打开。其他 `text/*` 文件和 Kitty 未识别为文本的部分源码、配置文件（如 `.sql`、`.go`、`.yml`）在当前窗口用终端编辑器打开。带 `#行号` 的链接优先跳到指定行。具体规则见 [Linux 配置](open-actions.conf) 和 [macOS 配置](open-actions-macos.conf)。

Linux 直接调用编辑器。macOS 通过登录 Shell 加载 PATH，让编辑器也能找到 `rg` 等命令。

还可以按 `Ctrl+Shift+P`，再按 `L` 插入整行、`W` 插入单词或 `H` 插入哈希值。参见 [Kitty hints 文档](https://sw.kovidgoyal.net/kitty/kittens/hints/)。

## kitten clipboard

https://sw.kovidgoyal.net/kitty/kittens/clipboard/

从shell脚本几乎可以将任意数据流复制到系统剪贴板

```
echo hooray | kitten clipboard
kitten clipboard picture.png
```
