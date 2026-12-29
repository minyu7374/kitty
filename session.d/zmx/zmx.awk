# 只替换预设布局中直接启动 zsh 的交互窗格，保留 zsh -c 和其他程序。
$1 == "new_tab" { tab = $2; pane = 0 }
$1 == "launch" && / zsh$/ && tab ~ /^(main|work|tool)$/ {
    name = tab == "tool" ? tab : tab "-" ++pane
    sub(/ zsh$/, " --env KITTY_ZMX_NAME=" name)
}
{ print }
