"""project_map 本地服务：只读扫描项目，渲染结构图。

启动：tools/project_map/.venv/Scripts/python.exe tools/project_map/app.py
（start.ps1 会自动建 venv / 装依赖 / 开浏览器）
"""

from __future__ import annotations

import threading
import time
from pathlib import Path

from flask import Flask, abort, jsonify, render_template, send_from_directory

import config
import scanner

ROOT: Path = scanner.ROOT
CACHE_TTL = 3.0  # 秒：连续刷新不重复扫描
PREVIEW_EXTS = {".gd", ".tres", ".tscn", ".md", ".json", ".py", ".ps1", ".cfg", ".godot", ".txt", ".sh"}
PREVIEW_MAX_LINES = 400

app = Flask(__name__)
_lock = threading.Lock()
_cache: dict = {"data": None, "ts": 0.0}


def get_data(force: bool = False) -> dict:
    with _lock:
        now = time.time()
        if force or _cache["data"] is None or now - _cache["ts"] > CACHE_TTL:
            _cache["data"] = scanner.scan()
            _cache["ts"] = now
        return _cache["data"]


@app.route("/")
def index():
    return render_template("index.html", data=get_data())


@app.route("/api/data")
def api_data():
    return jsonify(get_data())


@app.route("/api/rescan")
def api_rescan():
    return jsonify(get_data(force=True))


@app.route("/font/<path:name>")
def font(name: str):
    """页面用游戏内置字体，和 Era 屏完全同款。"""
    return send_from_directory(ROOT / "assets" / "fonts", name)


@app.route("/raw/<path:rel>")
def raw(rel: str):
    """只读源码预览（详情抽屉用）。"""
    target = (ROOT / rel).resolve()
    if ROOT not in target.parents:
        abort(403)
    if not target.exists() or target.is_dir():
        abort(404)
    if target.suffix.lower() not in PREVIEW_EXTS:
        abort(403)
    text = target.read_text(encoding="utf-8", errors="replace")
    lines = text.splitlines()
    return jsonify({
        "path": rel,
        "total": len(lines),
        "truncated": len(lines) > PREVIEW_MAX_LINES,
        "lines": lines[:PREVIEW_MAX_LINES],
    })


if __name__ == "__main__":
    import os

    port = int(os.environ.get("PROJECT_MAP_PORT", config.PORT))
    print(f"project map -> http://127.0.0.1:{port}")
    app.run(host="127.0.0.1", port=port, debug=False, threaded=True)
