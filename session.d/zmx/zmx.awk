$1 == "new_tab" { tab = $2; pane = 0 }
# agent 首次启动时执行布局里的原命令，重连时由 zmx 接回同一进程。
tab == "agent" && $1 == "launch" {
    # macOS 下由 zmx 启动 zsh 时，Kitty 不再代为加载登录环境。
    if (platform == "Darwin" && $2 == "zsh" && $3 == "-c")
        $3 = "-lc"
    $1 = "launch --env KITTY_ZMX_NAME=agent \"" ENVIRON["HOME"] "/.config/kitty/session.d/zmx/zmx.sh\" --zmx-run"
}
# 其他布局只接管交互式 zsh，保留时钟、翻译和 Herdr 等程序。
$1 == "launch" && / zsh$/ && tab ~ /^(main|work|tool)$/ {
    name = tab == "tool" ? tab : tab "-" ++pane
    sub(/ zsh$/, " --env KITTY_ZMX_NAME=" name)
}
{ print }
