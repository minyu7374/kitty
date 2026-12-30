#!/bin/sh

name=${KITTY_ZMX_NAME:-kitty-$KITTY_PID-$KITTY_WINDOW_ID}
case "${1:-}" in
    --zmx-run)
        shift
        set -- "$name" "$@"
        ;;
    --zmx-ssh)
        # 直接启动 SSH 的分屏没有本地 shell，创建会话时就要带上标签。
        host=$2
        set -- --labels "ssh=$host" "$name" kitten ssh ${3:+"--kitten=cwd=$3"} "$host"
        ;;
    "")
        set -- "$name" kitten run-shell --shell "$SHELL"
        ;;
    *)
        # Kitty 探测登录环境和打开文件时会传入参数，交给原 shell 执行。
        exec "$SHELL" "$@"
        ;;
esac
unset KITTY_ZMX_NAME
exec "${KITTY_ZMX_BIN:-zmx}" attach "$@"
