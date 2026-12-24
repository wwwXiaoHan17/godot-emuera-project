#!/usr/bin/env python3
"""扫描 production 文案里「不在字符集内」的字符。

背景：GEMono SC 关闭了系统回退，字符集外的字符会直接画 .notdef 方块、且行高不变，
但不会报错。字体契约测试只检查 charset.txt 里的字符，抓不到「原本就不在字符集里」的
字符（例如 2026-11 标题屏的 ⬡）。本脚本补上这道构建期防线。

真源：tools/font/charset.txt（由 rebuild_font.py 生成）。
范围：默认 scripts/（含 scripts/game/）下的 .gd/.tscn/.tres/.erb；跳过注释行（strip 后以 # 开头）。
退出码：0 = 无命中；1 = 有命中（可作 CI 闸门）。

用法：
  python tools/font/scan_charset.py
  python tools/font/scan_charset.py --roots game scripts content
  python tools/font/scan_charset.py --charset tools/font/charset.txt --quiet
"""

import argparse
import os
import sys
import unicodedata

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

DEFAULT_ROOTS = ("scripts",)
DEFAULT_EXTS = (".gd", ".tscn", ".tres", ".erb")
CHARSET_PATH = os.path.join("tools", "font", "charset.txt")

# 与 font_guard.gd 的 _INVISIBLE_RANGES 保持一致：不可见/格式类字符缺字形不报警。
INVISIBLE_RANGES = (
    (0x200B, 0x200F),
    (0x2028, 0x202F),
    (0x2060, 0x206F),
    (0xFE00, 0xFE0F),
    (0xFEFF, 0xFEFF),
)


def load_charset(path: str) -> set:
    with open(path, encoding="utf-8") as fh:
        return set(fh.read())


def is_invisible(cp: int) -> bool:
    return any(lo <= cp <= hi for lo, hi in INVISIBLE_RANGES)


def iter_files(roots, exts):
    for root in roots:
        if not os.path.isdir(root):
            print("WARN 目录不存在，跳过：%s" % root, file=sys.stderr)
            continue
        for dirpath, dirnames, filenames in os.walk(root):
            dirnames[:] = sorted(d for d in dirnames if d not in (".godot", "__pycache__", ".venv"))
            for name in sorted(filenames):
                if name.endswith(exts):
                    yield os.path.join(dirpath, name)


def scan_file(path: str, charset: set):
    hits = []
    try:
        with open(path, encoding="utf-8", errors="replace") as fh:
            for lineno, line in enumerate(fh, 1):
                if line.lstrip().startswith("#"):
                    continue
                for col, ch in enumerate(line, 1):
                    cp = ord(ch)
                    if cp < 0x20 or ch in charset or is_invisible(cp):
                        continue
                    hits.append((path, lineno, col, cp, ch))
    except OSError as exc:
        print("WARN 读不了文件：%s（%s）" % (path, exc), file=sys.stderr)
    return hits


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--charset", default=CHARSET_PATH, help="字符集真源（默认 tools/font/charset.txt）")
    ap.add_argument("--roots", nargs="+", default=list(DEFAULT_ROOTS), help="扫描目录（默认 game scripts）")
    ap.add_argument("--exts", nargs="+", default=list(DEFAULT_EXTS), help="扫描扩展名")
    ap.add_argument("--quiet", action="store_true", help="只输出汇总")
    args = ap.parse_args()

    if not os.path.isfile(args.charset):
        print("ERROR 找不到字符集真源：%s（先跑 rebuild_font.py）" % args.charset)
        return 2
    charset = load_charset(args.charset)
    if not charset:
        print("ERROR 字符集为空：%s" % args.charset)
        return 2

    all_hits = []
    file_count = 0
    for path in iter_files(tuple(args.roots), tuple(args.exts)):
        file_count += 1
        all_hits.extend(scan_file(path, charset))

    if all_hits and not args.quiet:
        for path, lineno, col, cp, ch in all_hits:
            try:
                name = unicodedata.name(ch)
            except ValueError:
                name = "?"
            print("CHARSET_OUT %s:%d:%d U+%04X %s %s" % (path, lineno, col, cp, ch, name))
    print("RESULT files=%d charset=%d hits=%d" % (file_count, len(charset), len(all_hits)))
    if all_hits:
        print("提示：这些符号要显示，得先补进 rebuild_font.py 的 DECLARED_BLOCKS/PRESENT_BLOCKS 并重建字体。")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
