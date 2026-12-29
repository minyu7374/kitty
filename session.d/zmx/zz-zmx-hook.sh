# 在 kitty.sh 之后加载，仅为启用 zmx 的 Kitty 扩展命令。
[[ -n "${KITTY_ZMX:-}" ]] || return 0

# 直接打开指定会话，避免先创建一个空会话。
function kz {
    if (( $# == 0 )); then
        "${KITTY_ZMX_BIN:-zmx}" list
    else
        kitten @ launch --type=tab --cwd="$PWD" --env "KITTY_ZMX_NAME=$1"
    fi
}

[[ -n "${ZMX_SESSION:-}" ]] || return 0

# 只继承单个直连目标。子 Shell 内清理标签，避免覆盖用户的退出钩子。
_kitty_zmx_kssh() (
    local zmx="${KITTY_ZMX_BIN:-zmx}"
    if [[ $# == 1 && -n "$1" && "$1" != -* && "${1##*@}" != jump-* ]]; then
        if "$zmx" set . "ssh=$1"; then
            trap '"$zmx" set . ssh=' EXIT
        fi
    fi
    kitty +kitten ssh "$@"
)
alias kssh='_kitty_zmx_kssh'

if [[ -n "${ZSH_VERSION:-}" && $- == *i* ]]; then
    # 重连时可能停在旧提示符上，在第一条命令执行前更新窗口编号和 socket。
    function _kitty_zmx_sync_window {
        local name value
        while IFS='=' read -r name value; do
            case "$name" in
                KITTY_LISTEN_ON|KITTY_PID|KITTY_WINDOW_ID) export "$name=$value" ;;
            esac
        done < <("${KITTY_ZMX_BIN:-zmx}" print-env .)
    }
    autoload -Uz add-zsh-hook
    add-zsh-hook preexec _kitty_zmx_sync_window
fi
