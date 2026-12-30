#!/bin/bash
# set -x

code_dir="$(cd "$(dirname "$0")" && pwd)"
platform="$(uname -s)"

# 每个配置只选一个版本。macOS 优先使用同名的 -macos 文件。
select_kitty_config() {
    local file="$1"
    local macos_file="${file%.*}-macos.${file##*.}"
    if [[ "$platform" == Darwin && -f "$code_dir/$macos_file" ]]; then
        file="$macos_file"
    fi
    printf '%s\n' "$file"
}

kitty_dir=~/.config/kitty
mkdir -p "$kitty_dir"

IFS=',' read -r -a tabs <<<"${KITTY_SESSION_TABS:-main}"
: >"$kitty_dir/session.conf"
for tab in "${tabs[@]}"; do
    layout=$(select_kitty_config "session.d/$tab.conf")
    if [[ -f "$code_dir/$layout" ]]; then
        cat "$code_dir/$layout" >>"$kitty_dir/session.conf"
        printf '\n' >>"$kitty_dir/session.conf"
    else
        printf 'Unknown Kitty session tab: %s\n' "$tab" >&2
    fi
done

# 未设置时启用 zmx，显式设为空时关闭所有模块。
IFS=',' read -r -a modules <<<"${KITTY_SESSION_MODULES-zmx}"
: >"$kitty_dir/session-options.conf"
for module in "${modules[@]}"; do
    module_dir="session.d/$module"
    options=$(select_kitty_config "$module_dir/$module.kitty")
    if [[ ! -f "$code_dir/$options" ]]; then
        printf 'Unknown Kitty session module: %s\n' "$module" >&2
        continue
    fi
    printf 'include %s\n' "$options" >>"$kitty_dir/session-options.conf"

    # 启用模块但没有有效标签时使用固定布局，避免每次启动都创建匿名会话。
    if [[ ! -s "$kitty_dir/session.conf" ]]; then
        cat "$code_dir/$(select_kitty_config session.d/main.conf)" >"$kitty_dir/session.conf"
    fi
    # 模块只处理生成的会话文件，原始布局保持独立。
    filter="$code_dir/$module_dir/$module.awk"
    if [[ -f "$filter" ]]; then
        layout=$(awk -v platform="$platform" -f "$filter" "$kitty_dir/session.conf") || exit 1
        printf '%s\n' "$layout" >"$kitty_dir/session.conf"
    fi
done

ln -nsf "$code_dir/session.d" "$kitty_dir/session.d"

cd "$kitty_dir" || exit 1
ln -sf "$code_dir"/*.py .
for file in "$code_dir"/*.conf; do
    [[ "$file" == *-macos.conf ]] && continue
    name=${file##*/}
    ln -sf "$code_dir/$(select_kitty_config "$name")" "$name"
done

mkdir -p ~/.sh.d
cp -f "$code_dir"/kitty.sh ~/.sh.d/
for hook in "$code_dir"/session.d/*/zz-*-hook.sh; do
    [[ -f "$hook" ]] && ln -sf "$hook" ~/.sh.d/
done

local_conf_dir="$HOME/.config"
if [[ "$platform" == Darwin ]]; then
    local_conf_dir="$HOME/Library/Application Support/"
else
    mkdir -p ~/.local/share/applications
    ln -sf "$code_dir"/kitty-tool.desktop ~/.local/share/applications/
fi
mkdir -p "$local_conf_dir" && ln -nsf {"$code_dir","$local_conf_dir"}/clock-rs

# 其他三方组件安装
# # vim-kitty-navigator
# for file in get_layout.py pass_keys.py; do
#   wget https://raw.githubusercontent.com/knubie/vim-kitty-navigator/refs/heads/master/$file -O $file
# done
# smart-splits v3 通过 socket 通信；Shell 方向缩放使用仓库内的 relative_resize.py。

printf '\nCompanion configs are not installed automatically.\n'

printf '\ntmux:\n'
printf 'Merge %s into %s.\n' "$code_dir/tmux/tmux.conf" "$HOME/.tmux.conf"
printf 'Refer to %s for predefined session management.\n' "$code_dir/tmux/tmuxrc"

printf '\nHerdr:\n'
printf 'Merge %s into %s.\n' "$code_dir/herdr/workspace-management.toml" "$HOME/.config/herdr/config.toml"
printf 'Install the shared smart-splits v3 backend and Herdr navigation plugin:\n'
printf '  bash %s\n' "$code_dir/herdr/install.sh"
