import os
from urllib.parse import urlsplit

from kitty.fast_data_types import get_options
from kitty.utils import get_hostname
from kitty.window import CwdRequest, CwdRequestType


def handle_result(args, data, target_window_id, boss, extra_cli_args):
    window = boss.window_id_map.get(target_window_id)
    if window is None:
        return

    cwd = CwdRequest(window, CwdRequestType.last_reported).cwd_of_child or data["cwd"]
    for match in data["match"]:
        if match:
            path = os.path.join(cwd, os.path.expanduser(match))
            boss.open_url(os.path.normpath(path), get_options().open_url_with)


def on_load(boss, data):
    # 重载配置时，已有窗口不会自动获得新的 watcher。
    for window in boss.all_windows:
        _install_link_handler(window)


def on_resize(boss, window, data):
    # 新窗口第一次设置尺寸时安装，保留其他 kitten 自带的链接处理器。
    _install_link_handler(window)


def _install_link_handler(window):
    if window.open_url_handler is None:
        window.open_url_handler = _open_local_link


def _open_local_link(boss, window, url, hyperlink_id, cwd):
    # Kitty 按大小写比较主机名，可能把本机的 file:// 链接当作 SSH 文件。
    if not hyperlink_id or not url.lower().startswith("file://"):
        return False
    try:
        link = urlsplit(url)
    except ValueError:
        return False
    hostname = get_hostname()
    if not link.netloc or link.netloc == hostname or link.netloc.lower() != hostname.lower():
        return False
    window.open_url(link._replace(netloc="").geturl(), hyperlink_id, cwd=cwd)
    return True
