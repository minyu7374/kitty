import os
import re
import subprocess

from kittens.tui.handler import result_handler
from kitty.child import default_env
from kitty.fast_data_types import add_timer, get_options
from kitty.launch import launch, parse_launch_args
from kitty.utils import log_error, resolved_shell, which
from kitty.window import path_from_osc7_url


AUTO_NAME = r"kitty-[0-9]+-[0-9]+"


def main(args):
    pass


@result_handler(no_ui=True)
def handle_result(args, answer, target_window_id, boss):
    window = boss.window_id_map.get(target_window_id)
    if window is None:
        return
    name = session_name(window)
    host = ssh_host(name) if name else ""
    opts, cmd = parse_launch_args(args[1:])
    if host:
        cwd = path_from_osc7_url(window.screen.last_reported_cwd or b"")
        cmd = [*resolved_shell(get_options()), "--zmx-ssh", host, cwd]
    else:
        opts.cwd = "last_reported"
    launch(boss, opts, cmd)


def ssh_host(name):
    # 本地会话没有 ssh 标签，zmx get 会返回非零状态。
    try:
        return zmx_output("get", name, "ssh", timeout=0.5).strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def on_load(boss, data):
    if boss.cached_values.get("zmx-tabs"):
        # 等 session.conf 中的启动标签和分屏就位。
        add_timer(lambda _: restore_tabs(boss), 0, False)


def on_close(boss, window, data):
    # 单独关闭分屏或 Ctrl+B d 时，系统窗口仍在，不记入下次启动布局。
    if not boss.shutting_down and window.os_window_id in boss.os_window_map:
        return
    tab = window.tabref()
    # Kitty 为每个分屏调用一次 on_close，整个标签只需记录一次。
    if not tab or window is not next(iter(tab)):
        return
    panes = [(w.id, session_name(w)) for w in tab]
    if any(re.fullmatch(AUTO_NAME, name) for _, name in panes):
        tabs = boss.cached_values.setdefault("zmx-tabs", [])
        tabs.append((panes, tab.current_layout.serialize(tab.windows)))


def restore_tabs(boss):
    presets = {
        name: w.tabref() for w in boss.all_windows
        if (name := w.child.final_env.get("KITTY_ZMX_NAME"))
    }
    if not presets:
        return
    try:
        sessions = zmx_output("list", timeout=2)
    except (OSError, subprocess.SubprocessError) as error:
        log_error(f"zmx list: {error}")
        return

    # 只接回仍存活且没有客户端的自动命名会话。预设分屏由 session.conf 启动。
    detached = set(re.findall(rf"^\s*name=({AUTO_NAME})\s+pid=\d+\s+clients=0\b", sessions, re.M))
    for panes, layout in boss.cached_values.pop("zmx-tabs", []):
        names = [name for _, name in panes]
        tab = next((presets[name] for name in names if name in presets), None)
        for name in names:
            if name not in detached:
                continue
            detached.remove(name)
            args = ["--keep-focus", "--env", f"KITTY_ZMX_NAME={name}"]
            args.append("--location=split" if tab else "--type=tab")
            window = launch(boss, *parse_launch_args(args), target_tab=tab)
            tab = window.tabref()

        # 只有分屏一一对应时，才能用原窗口编号恢复拆分位置和比例。
        if tab and names == [w.child.final_env.get("KITTY_ZMX_NAME", "") for w in tab]:
            for (old_id, _), window in zip(panes, tab):
                window.serialized_id = old_id
            tab.current_layout.unserialize(layout, tab.windows)
            tab.relayout()


def session_name(window):
    cmd = window.child.cmdline
    if len(cmd) < 3 or os.path.basename(cmd[0]) != "zmx" or cmd[1] != "attach":
        return ""
    if cmd[2] == "--labels":
        return cmd[4] if len(cmd) >= 5 else ""
    return cmd[2]


def zmx_output(*args, timeout):
    env = default_env()
    zmx = env.get("KITTY_ZMX_BIN") or which("zmx") or "zmx"
    return subprocess.check_output(
        [zmx, *args], env=env, text=True, timeout=timeout, stderr=subprocess.DEVNULL
    )
