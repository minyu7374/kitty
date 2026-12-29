#!/bin/sh

# Kitty 探测登录环境和打开文件时会传入参数，交给原 shell 执行。
if [ "$#" -gt 0 ] && [ "$1" != --zmx-ssh ]; then
    exec "$SHELL" "$@"
fi

name=${KITTY_ZMX_NAME:-kitty-$KITTY_PID-$KITTY_WINDOW_ID}
unset KITTY_ZMX_NAME
if [ "${1:-}" = --zmx-ssh ]; then
    # 直接启动 SSH 的分屏没有本地 shell，创建会话时就要带上标签。
    host=$2
    set -- kitten ssh ${3:+"--kitten=cwd=$3"} "$host"
    exec "${KITTY_ZMX_BIN:-zmx}" attach --labels "ssh=$host" "$name" "$@"
fi

exec "${KITTY_ZMX_BIN:-zmx}" attach "$name" kitten run-shell --shell "$SHELL"
