"""扫描项目结构，产出页面要的全部事实数据。

只读：不写项目任何文件。扫描结果交给 app.py 渲染。
"""

from __future__ import annotations

import os
import re
import time
from datetime import datetime
from pathlib import Path

import config

ROOT = Path(__file__).resolve().parents[2]

TEXT_EXTS = {".gd", ".py", ".ps1", ".md", ".json", ".tscn", ".tres", ".cfg", ".godot", ".txt"}
CLASS_RE = re.compile(r"^class_name\s+(\w+)", re.MULTILINE)
EXTENDS_RE = re.compile(r"^extends\s+([\w.]+)", re.MULTILINE)
PRELOAD_RE = re.compile(r'(?:preload|load)\("res://([^"]+)"\)')
IDENT_RE = re.compile(r"[A-Za-z_]\w*")

# 清单数据的展示口径（项目知识，不是扫描能得出的）
MANIFEST_NOTES = {
    "kojo": ("accent", "库 id = 角色 id（角色库）或自起名（场面库）；owner 播放时反查。"),
    "event": ("accent", "事件 id = 目录/文件名；只登记能独立运行的 EraEvent 脚本。"),
    "character": ("amber", "登记 ≠ 装配：CharacterUtility.ensure() 仍未 book.add()，owner 会是 null。"),
}


def _norm(path: Path | str) -> str:
    return str(path).replace("\\", "/")


def _layer_of(rel: str) -> str:
    for layer_id, _name, prefixes, _tone, _note in config.LAYERS:
        for prefix in prefixes:
            if rel == prefix or rel.startswith(prefix):
                return layer_id
    return "other"


def iter_files() -> list[str]:
    """项目内所有值得展示的文件（相对路径，正斜杠）。"""
    result: list[str] = []
    skip_paths = config.SKIP_PATHS
    for dirpath, dirnames, filenames in os.walk(ROOT):
        rel_dir = _norm(Path(dirpath).relative_to(ROOT))
        dirnames[:] = [d for d in dirnames if d not in config.SKIP_DIR_NAMES]
        if rel_dir and any(rel_dir == p or rel_dir.startswith(p + "/") for p in skip_paths):
            dirnames[:] = []
            continue
        for filename in sorted(filenames):
            if filename.endswith(config.HIDE_SUFFIXES):
                continue
            rel = filename if rel_dir in ("", ".") else rel_dir + "/" + filename
            result.append(rel)
    return result


def strip_code(text: str) -> str:
    """去掉注释与字符串，只留代码骨架（用于类名引用扫描）。"""
    out: list[str] = []
    i, n = 0, len(text)
    while i < n:
        ch = text[i]
        if ch == "#":
            j = text.find("\n", i)
            i = n if j < 0 else j
            continue
        if ch in ("'", '"'):
            quote = ch
            i += 1
            while i < n:
                if text[i] == "\\":
                    i += 2
                    continue
                if text[i] == quote:
                    i += 1
                    break
                i += 1
            out.append(" ")
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def scan() -> dict:
    started = time.perf_counter()
    all_files = iter_files()
    gd_files = [f for f in all_files if f.endswith(".gd")]

    files: list[dict] = []
    classes: dict[str, dict] = {}
    file_of_class: dict[str, str] = {}
    hard_edges: list[dict] = []
    code_of: dict[str, str] = {}

    for rel in all_files:
        full = ROOT / rel
        try:
            stat = full.stat()
        except OSError:
            continue
        ext = full.suffix.lower()
        loc = 0
        text = ""
        if ext in TEXT_EXTS:
            try:
                text = full.read_text(encoding="utf-8", errors="replace")
            except OSError:
                text = ""
            loc = text.count("\n") + (1 if text and not text.endswith("\n") else 0)
        tone = config.ISSUE_FILE_TONE.get(rel, "none")
        files.append({
            "path": rel,
            "name": full.name,
            "ext": ext.lstrip("."),
            "loc": loc,
            "mtime": datetime.fromtimestamp(stat.st_mtime).strftime("%Y-%m-%d %H:%M"),
            "mtime_ts": stat.st_mtime,
            "tone": tone,
            "layer": _layer_of(rel),
        })
        if ext == ".gd" and text:
            code = strip_code(text)
            code_of[rel] = code
            for m in PRELOAD_RE.finditer(text):
                hard_edges.append({"from": rel, "to": m.group(1)})
            cls = CLASS_RE.search(text)
            if cls:
                name = cls.group(1)
                ext_match = EXTENDS_RE.search(text)
                classes[name] = {
                    "name": name,
                    "path": rel,
                    "extends": ext_match.group(1) if ext_match else "",
                    "loc": loc,
                    "mtime": files[-1]["mtime"],
                    "layer": _layer_of(rel),
                    "tone": tone,
                    "external": rel.startswith("addons/"),
                }
                file_of_class[name] = rel

    # 类名引用（谁用了谁）：先抽标识符集合，再按类名查，避免 O(类×正则)
    refs: dict[str, list[str]] = {}
    for cls_name in classes:
        refs[cls_name] = []
    for rel, code in code_of.items():
        idents = set(IDENT_RE.findall(code))
        for cls_name in classes:
            if cls_name in idents and file_of_class[cls_name] != rel:
                refs[cls_name].append(rel)
    for name in refs:
        refs[name].sort()

    # 目录树
    tree: dict = {"name": ROOT.name, "path": "", "type": "dir", "children": []}
    index: dict[str, dict] = {"": tree}
    for item in files:
        parts = item["path"].split("/")
        parent_path = ""
        parent = tree
        for part in parts[:-1]:
            child_path = (parent_path + "/" + part) if parent_path else part
            node = index.get(child_path)
            if node is None:
                node = {"name": part, "path": child_path, "type": "dir", "children": []}
                index[child_path] = node
                parent["children"].append(node)
            parent = node
            parent_path = child_path
        file_node = {
            "name": item["name"], "path": item["path"], "type": "file",
            "ext": item["ext"], "loc": item["loc"], "mtime": item["mtime"],
            "tone": item["tone"], "layer": item["layer"],
        }
        parent["children"].append(file_node)

    def finalize(node: dict) -> dict:
        if node["type"] == "file":
            return node
        node["children"].sort(key=lambda c: (0 if c["type"] == "dir" else 1, c["name"].lower()))
        loc = 0
        count = 0
        for child in node["children"]:
            finalize(child)
            loc += child.get("loc", 0)
            count += child.get("count", 1)
        node["loc"] = loc
        node["count"] = count
        return node

    finalize(tree)

    # 层视图
    layers: list[dict] = []
    layer_file_count: dict[str, int] = {}
    for item in files:
        layer_file_count[item["layer"]] = layer_file_count.get(item["layer"], 0) + 1
    for layer_id, name, _prefixes, tone, note in config.LAYERS:
        layer_files = [f for f in files if f["layer"] == layer_id]
        modules: dict[str, dict] = {}
        for item in layer_files:
            parts = item["path"].split("/")
            key = "/".join(parts[:2]) if len(parts) > 2 else parts[0]
            mod = modules.setdefault(key, {"dir": key, "files": 0, "loc": 0})
            mod["files"] += 1
            mod["loc"] += item["loc"]
        key_classes = [
            classes[name] for name in config.KEY_CLASSES
            if name in classes and classes[name]["layer"] == layer_id
        ]
        layers.append({
            "id": layer_id, "name": name, "tone": tone, "note": note,
            "file_count": len(layer_files),
            "loc": sum(f["loc"] for f in layer_files),
            "modules": sorted(modules.values(), key=lambda m: -m["files"]),
            "key_classes": key_classes,
            "commands": sorted(
                [{"name": c["name"], "path": c["path"]} for c in classes.values() if c["layer"] == "command"],
                key=lambda c: c["name"],
            ) if layer_id == "command" else [],
        })
    other = [f for f in files if f["layer"] == "other"]
    if other:
        layers.append({
            "id": "other", "name": "根目录杂项", "tone": "gray", "note": "项目根的文件（配置 / 说明 / 忽略规则）",
            "file_count": len(other), "loc": sum(f["loc"] for f in other),
            "modules": [{"dir": f["path"], "files": 1, "loc": f["loc"]} for f in other],
            "key_classes": [], "commands": [],
        })

    # 内容清单
    manifests: list[dict] = []
    for kind, rel in (
        ("kojo", "game/kojos/kojo_manifest.gd"),
        ("event", "game/events/event_manifest.gd"),
        ("character", "game/characters/character_manifest.gd"),
    ):
        full = ROOT / rel
        if not full.exists():
            continue
        text = full.read_text(encoding="utf-8", errors="replace")
        kind_match = re.search(r'const KIND := &"([^"]+)"', text)
        dir_match = re.search(r'const DIR := "([^"]+)"', text)
        entries = []
        for m in re.finditer(r'&"([^"]+)"\s*:\s*preload\("res://([^"]+)"\)', text):
            entry_id, target = m.group(1), m.group(2)
            entry_class = next((n for n, c in classes.items() if c["path"] == target), "")
            entries.append({
                "id": entry_id,
                "path": target,
                "exists": (ROOT / target).exists(),
                "class": entry_class,
            })
        tone, note = MANIFEST_NOTES.get(kind, ("accent", ""))
        manifest_class = next((n for n, c in classes.items() if c["path"] == rel), "")
        consumers = [p for p in refs.get(manifest_class, []) if p != rel]
        manifests.append({
            "kind": kind,
            "kind_value": kind_match.group(1) if kind_match else "",
            "file": rel,
            "dir": dir_match.group(1) if dir_match else "",
            "entries": entries,
            "manifest_class": manifest_class,
            "consumers": consumers,
            "tone": tone,
            "note": note,
        })

    # 链路
    chains: list[dict] = []
    for chain in config.CHAINS:
        steps = []
        for step in chain["steps"]:
            step_path = step["path"]
            step_class = next((n for n, c in classes.items() if c["path"] == step_path), "")
            steps.append({
                "label": step["label"], "path": step_path, "note": step["note"],
                "class": step_class, "exists": (ROOT / step_path).exists(),
                "layer": _layer_of(step_path),
            })
        chains.append({"id": chain["id"], "name": chain["name"], "note": chain["note"], "steps": steps})

    # 测试
    check_names = sorted(p.stem for p in (ROOT / "tests").glob("check_*.tscn"))
    demo_names = sorted(p.stem for p in (ROOT / "tests").glob("demo_*.tscn"))
    failing = [n for n in config.CHECK_FAILING if n in check_names]

    # 问题
    issues = []
    for issue in config.KNOWN_ISSUES:
        issues.append({
            "tone": issue["tone"], "title": issue["title"], "detail": issue["detail"],
            "refs": [{"path": r, "exists": (ROOT / r).exists() or r.endswith("/")} for r in issue["refs"]],
        })

    gd_loc = sum(f["loc"] for f in files if f["ext"] == "gd")
    elapsed_ms = int((time.perf_counter() - started) * 1000)

    return {
        "generated_at": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
        "scan_ms": elapsed_ms,
        "root": _norm(ROOT),
        "project_name": ROOT.name,
        "stats": {
            "files": len(files),
            "gd_files": len(gd_files),
            "gd_loc": gd_loc,
            "classes": len(classes),
            "checks": len(check_names),
            "checks_failing": len(failing),
            "demos": len(demo_names),
            "issues_red": sum(1 for i in issues if i["tone"] == "red"),
            "issues_amber": sum(1 for i in issues if i["tone"] == "amber"),
            "issues_gray": sum(1 for i in issues if i["tone"] == "gray"),
            "layers": len(layers),
        },
        "files": files,
        "classes": classes,
        "refs": refs,
        "hard_edges": hard_edges,
        "tree": tree,
        "layers": layers,
        "chains": chains,
        "manifests": manifests,
        "issues": issues,
        "reader": {
            "class": "ContentManifestReader",
            "path": "scripts/engine/data/content_manifest_reader.gd",
            "api": ["parts()", "entries()", "ids()", "get_entry()", "unregistered()"],
            "files": refs.get("ContentManifestReader", []),
        },
        "tests": {
            "checks": check_names,
            "demos": demo_names,
            "failing": failing,
            "passing": [n for n in check_names if n not in failing],
            "total": config.CHECK_TOTAL,
            "run_at": config.CHECK_RUN_AT,
            "reason": config.CHECK_FAILING_REASON,
        },
    }


if __name__ == "__main__":
    import json
    data = scan()
    print(json.dumps({
        "stats": data["stats"],
        "layers": [(l["id"], l["file_count"], len(l["key_classes"])) for l in data["layers"]],
        "manifests": [(m["kind"], m["entries"], m["consumers"]) for m in data["manifests"]],
        "chains": [(c["id"], len(c["steps"])) for c in data["chains"]],
        "tests": (data["tests"]["total"], len(data["tests"]["failing"])),
        "scan_ms": data["scan_ms"],
    }, ensure_ascii=False, indent=2))
