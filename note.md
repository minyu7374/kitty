# 一些重要功能的记录

## 启动标签和 zmx 会话

在项目目录运行 `./install.sh`，默认打开 `main`、`agent` 两个标签，并启用 [zmx](https://zmx.sh/) 保留和恢复 Shell 和 Codex 会话。使用前请先安装 zmx 和 Codex CLI。

- `KITTY_SESSION_TABS` 指定启动标签及顺序，默认值为 `main,agent`。
- `KITTY_SESSION_MODULES` 指定功能模块，默认值为 `zmx`。显式设为空可关闭所有模块。单独调整标签不会关闭 zmx。

```bash
./install.sh                                         # 默认打开 main、agent，启用 zmx
KITTY_SESSION_TABS=main,work,agent ./install.sh       # 加上 work，仍启用 zmx
KITTY_SESSION_MODULES= ./install.sh                   # 保留默认标签，关闭 zmx
KITTY_SESSION_TABS=work KITTY_SESSION_MODULES= ./install.sh  # 只开 work，使用普通 shell
KITTY_SESSION_TABS=herdr ./install.sh                 # 只开 Herdr 标签
```

安装脚本从 `session.d/<标签名>.conf` 读取标签布局，从 `session.d/<模块名>/<模块名>.kitty` 读取整个 Kitty 实例的设置。重新加载配置后，新建标签和分屏使用新的设置。启动标签在下次打开 Kitty 时生效。

顶层配置、启动标签和功能模块都按同一规则选择文件。macOS 优先使用同名的 `-macos` 版本，缺少时回退到普通版。Linux 只使用普通版。

zmx 模块的文件集中在 `session.d/zmx/`。启用时，安装脚本用 `zmx.awk` 为生成的 `session.conf` 添加会话名。关闭时直接使用原始布局里的启动命令。

`agent` 在两端共用 `zsh -c "exec codex"`。macOS 上由 zmx 启动 zsh 时，Kitty 不再代为加载登录环境，因此只有这条启动路径由 `zmx.awk` 改用 `zsh -lc`。

两端共用 `zmx.kitty` 配置环境变量、快捷键和会话恢复。Kitty 启动分屏时运行 `zmx.sh`，由脚本选择会话名并执行 `zmx attach`。Kitty 探测登录环境或调用编辑器时，脚本把参数交给用户的 Shell。

Linux 通过 PATH 查找 zmx。macOS 的 `zmx-macos.kitty` 加载公共配置后，用 `KITTY_ZMX_BIN` 指定 `/usr/local/bin/zmx`，从 Dock 启动时也能找到它。若安装位置不同，只需在这里改一次。启动、恢复、`kz` 列表和 zsh 重连都使用这个路径。

选中 `zmx` 后，预设的交互分屏按固定名称接回。时钟、翻译、GHCi 和 Herdr 仍直接运行各自的命令。

| 启动标签 | zmx 会话名 | 首次启动目录 |
| --- | --- | --- |
| `main` | `main-1`、`main-2` | `~` |
| `agent` | `agent` | `~/Workspace` |
| `work` | `work-1`、`work-2` | `~/Workspace` |
| `tool` | `tool` | `~` |

`agent` 首次启动时运行 Codex CLI。关闭标签或退出 Kitty 后，重新打开 Kitty 会接回同一个 Codex 进程，也可以用 `kz agent` 手动接回。退出 Codex 或重启电脑后，原进程结束，下次启动 Kitty 会新建会话。关闭 zmx 时，`agent` 每次直接启动 Codex。

`Ctrl+Shift+T` 新建的标签和新增分屏各自使用 `kitty-<Kitty 进程号>-<窗口编号>`。退出整个 Kitty 窗口时，`zmx.py` 在 Kitty 缓存中记录这些分屏的会话名和布局。下次启动时，只自动接回仍在运行且没有其他客户端连接的会话。分屏都在时恢复原来的位置和比例。

- `kz` 列出会话，`echo "$ZMX_SESSION"` 查看当前名称。
- `kz api` 在新标签中接回 `api`。第一次使用时在当前目录创建它。
- `zmx attach api` 在当前分屏切换到 `api`，原会话继续运行。
- `Ctrl+\` 切回上一个分屏。按 `Ctrl+B`，松开后按 `d`，只断开当前 zmx 分屏，同一会话的其他连接不受影响。
- 关闭分屏、标签或退出 Kitty 都会保留会话。要结束会话，在对应 shell 里执行 `exit`。

单独关闭的临时标签和分屏可用 `kz <名称>` 接回。更新配置前已经启动的普通 shell 需要重开 Kitty 才会使用 zmx。机器重启后进程会结束。

### 远程分屏

本地 Bash 和 Zsh 在 `kitty.sh` 之后加载 `~/.sh.d/zz-zmx-hook.sh`。只有启用 zmx 的交互会话才会覆盖 `kssh`。已运行的 zmx 会话可以在本地 Shell 中执行 `source ~/.sh.d/zz-zmx-hook.sh`，下一次使用 `kssh` 时生效。

执行 `kssh home` 或 `kssh user@host` 后，用 `Ctrl+B → -` 或 `Ctrl+B → \` 分屏会新建独立的 zmx 会话，连接同一主机并继承远端上报的目录。新分屏可以继续分屏。原窗口的 SSH 命令结束时清除主机标签。直接启动 SSH 的新分屏在退出远程 Shell 时结束。

`jump-*`、带额外参数的 `kssh` 和普通 `ssh` 不标记主机。要强制打开本地分屏，按 `Ctrl+Shift+B` 后再按 `Shift+-` 或 `Shift+\`。

在项目目录运行预设分屏和重连测试。

```bash
kitty +runpy 'import runpy; runpy.run_path("tests/test_zmx_sessions.py", run_name="__main__")'
```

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
