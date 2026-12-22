#!/usr/bin/env python3
"""重建 GEMono SC（godot-emuera-project 定制字体）。

基底：EraMono SC（等距时代黑体 SC，SIL OFL 1.1，源自 Sarasa Gothic 血统）。
只做四件事，不改字形轮廓：
  1. 逐字符 advance 对齐 MS Gothic 语义（全角 1em / 半角 0.5em），使 ERB 字符画
     （┏━━┓ / ▰▱█░ / ①★☆ 等）与 Emuera 的列对齐口径一致；
  2. .notdef 改为全角 advance，缺字时占满一格不发散；
  3. 子集化到固定字符集（ASCII + GB2312 + 标点/假名/符号区 + 常用游戏符号 + 扩展符号区段）；
  4. 改名 GE Mono SC / GEMonoSC-Regular，保留 OFL 版权与许可声明。
垂直度量保持 EraMono 原生（asc 880 / desc -400 @upem 1000 → 16px 字号行高 22px），
本字体不承诺 17px 行高。

字符集策略（2026-11-23 起）：
  - DECLARED_BLOCKS：整段声明、缺字记账。源字体没有的码点也纳入字符集，进
    charset_missing.txt，运行时画全角 .notdef；好处是上游字体升级后重建即自动受益。
  - PRESENT_BLOCKS：只收源字体实有字形，不外扩缺字账本；符号/图形区段默认走这一档。
  - EXCLUDED_CODEPOINTS：advance 不在 {500,1000} 的码点，永不纳入
    （契约测试 tests/check_font_contract.gd 只认 8px/16px 两档）。

依赖：pip install fonttools
用法：
  python rebuild_font.py --src "EraMono SC.ttf" --ms "MS Gothic.ttf" --out "GEMono-SC.ttf" \
      --report "../tools/font/build_report.json"
"""

import argparse
import json
import os
import sys

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")   # 缺字清单含 bidi 控制符，避免 GBK 控制台报错

FAMILY = "GE Mono SC"
PS_NAME = "GEMonoSC-Regular"
VERSION_NUM = "1.001"
VERSION = "Version %s; GEMono custom build" % VERSION_NUM

REPLACE_NAME_IDS = (1, 2, 3, 4, 5, 6, 16, 17, 18, 21, 22)

# 整段声明（缺字记账）的区段：先加 U+2B00–2BFF（⬡、⬠、⬢ 等装饰符号就在这一区）。
DECLARED_BLOCKS = [
    (0x2B00, 0x2BFF, "Miscellaneous Symbols and Arrows"),
]

# 只收源字体实有字形的区段：覆盖 Emuera/ERB 文案里可能出现的符号、数学、标点与图形。
# 表里保留源字体暂无字形的区段（如麻将/纸牌/交通/棋类），便于日后上游升级时自动吸收。
PRESENT_BLOCKS = [
    (0x2070, 0x209F, "Superscripts and Subscripts"),
    (0x20A0, 0x20CF, "Currency Symbols"),
    (0x20D0, 0x20FF, "Combining Diacritical Marks for Symbols"),
    (0x2100, 0x214F, "Letterlike Symbols"),
    (0x2150, 0x218F, "Number Forms"),
    (0x2200, 0x22FF, "Mathematical Operators"),
    (0x2300, 0x23FF, "Miscellaneous Technical"),
    (0x2400, 0x243F, "Control Pictures"),
    (0x2440, 0x245F, "Optical Character Recognition"),
    (0x27C0, 0x27EF, "Miscellaneous Mathematical Symbols-A"),
    (0x27F0, 0x27FF, "Supplemental Arrows-A"),
    (0x2800, 0x28FF, "Braille Patterns"),
    (0x2900, 0x297F, "Supplemental Arrows-B"),
    (0x2980, 0x29FF, "Miscellaneous Mathematical Symbols-B"),
    (0x2A00, 0x2AFF, "Supplemental Mathematical Operators"),
    (0x2E00, 0x2E7F, "Supplemental Punctuation"),
    (0xFE50, 0xFE6F, "Small Form Variants"),
    (0x1F000, 0x1F02F, "Mahjong Tiles"),
    (0x1F030, 0x1F09F, "Domino Tiles"),
    (0x1F0A0, 0x1F0FF, "Playing Cards"),
    (0x1F100, 0x1F1FF, "Enclosed Alphanumeric Supplement"),
    (0x1F200, 0x1F2FF, "Enclosed Ideographic Supplement"),
    (0x1F300, 0x1F5FF, "Miscellaneous Symbols and Pictographs"),
    (0x1F600, 0x1F64F, "Emoticons"),
    (0x1F650, 0x1F67F, "Ornamental Dingbats"),
    (0x1F680, 0x1F6FF, "Transport and Map Symbols"),
    (0x1F700, 0x1F77F, "Alchemical Symbols"),
    (0x1F780, 0x1F7FF, "Geometric Shapes Extended"),
    (0x1F800, 0x1F8FF, "Supplemental Arrows-C"),
    (0x1F900, 0x1F9FF, "Supplemental Symbols and Pictographs"),
    (0x1FA00, 0x1FA6F, "Chess Symbols"),
    (0x1FA70, 0x1FAFF, "Symbols and Pictographs Extended-A"),
    (0x1FB00, 0x1FBFF, "Symbols for Legacy Computing"),
]

# 永不纳入的码点：advance 超出 {500,1000} 契约（两/三个 em 宽的破折号）。
EXCLUDED_CODEPOINTS = {
    0x2E3A: "TWO-EM DASH：advance 2000/1000 em，超出 {500,1000} 契约",
    0x2E3B: "THREE-EM DASH：advance 3000/1000 em，超出 {500,1000} 契约",
}


def build_charset(src_cmap: dict) -> str:
    """子集字符集。

    ASCII + GB2312 全集 + 标点/假名/符号区 + 常用游戏符号；
    DECLARED_BLOCKS 整段纳入，PRESENT_BLOCKS 只收 [param src_cmap] 里实有的码点。
    """
    chars = set()
    chars.update(chr(c) for c in range(0x20, 0x7F))
    for hi in range(0xA1, 0xF8):                      # GB2312 全集
        for lo in range(0xA1, 0xFF):
            try:
                chars.add(bytes([hi, lo]).decode("gb2312"))
            except Exception:
                pass
    for a, b in [(0x2000, 0x206F), (0x2190, 0x21FF), (0x2460, 0x24FF), (0x2500, 0x257F),
                 (0x2580, 0x259F), (0x25A0, 0x25FF), (0x2600, 0x26FF), (0x2700, 0x27BF),
                 (0x3000, 0x303F), (0x3040, 0x309F), (0x30A0, 0x30FF), (0x31F0, 0x31FF),
                 (0xFE30, 0xFE4F), (0xFF00, 0xFFEF)]:
        chars.update(chr(c) for c in range(a, b + 1))
    chars.update("♥★☆♪♫→←↑↓■□▲△▼▽◆◇○●◎✓✗")
    # 补充字符（GB2312 与上面的区段都不含，eraTW 彩色地图/普通文案会用到）：
    # ∬ 卍 是地图里的符号；· 是间隔号。EraMono 有字形、MS Gothic 有度量基准。
    chars.update("∬卍·")
    # 扩展符号区段：整段声明 / 只收实有两档
    for a, b, _name in DECLARED_BLOCKS:
        chars.update(chr(c) for c in range(a, b + 1))
    for a, b, _name in PRESENT_BLOCKS:
        chars.update(chr(c) for c in range(a, b + 1) if c in src_cmap)
    return "".join(sorted(c for c in chars if ord(c) not in EXCLUDED_CODEPOINTS))


def block_coverage(src_cmap: dict, dst_cmap: dict) -> list:
    """按区段统计：声明的码点数 / 源字体实有 / 产物里仍然缺的。"""
    rows = []
    for mode, blocks in (("declared", DECLARED_BLOCKS), ("present", PRESENT_BLOCKS)):
        for a, b, name in blocks:
            cps = [cp for cp in range(a, b + 1) if cp not in EXCLUDED_CODEPOINTS]
            present = [cp for cp in cps if cp in src_cmap]
            rows.append({
                "block": "U+%04X-U+%04X" % (a, b),
                "name": name,
                "mode": mode,
                "cps": len(cps),
                "present": len(present),
                "missing": len(cps) - len(present),
                "in_font": sum(1 for cp in cps if cp in dst_cmap),
            })
    return rows


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", required=True, help="EraMono SC.ttf（原始基底，upem 1000）")
    ap.add_argument("--ms", required=True, help="MS Gothic.ttf（advance 语义基准）")
    ap.add_argument("--out", required=True, help="输出 .ttf")
    ap.add_argument("--report", default=None, help="校验报告 JSON 输出路径；同时写出 charset.txt / charset_missing.txt")
    args = ap.parse_args()

    from fontTools import subset
    from fontTools.ttLib import TTFont

    font = TTFont(args.src)
    ms = TTFont(args.ms)
    upem = font["head"].unitsPerEm
    ms_upem = ms["head"].unitsPerEm
    half, full = upem // 2, upem

    cmap = font.getBestCmap()
    ms_cmap = ms.getBestCmap()
    charset = build_charset(cmap)
    hmtx = font["hmtx"]
    ms_hmtx = ms["hmtx"]

    # 1) 逐字符对齐 MS Gothic 语义
    fixed_full = fixed_half = skipped = kept = 0
    for ch in charset:
        cp = ord(ch)
        gname = cmap.get(cp)
        if gname is None:
            continue
        mg = ms_cmap.get(cp)
        if mg is None:
            kept += 1                          # 基准字体没有 → 保留 EraMono 原生 advance
            continue
        ratio = ms_hmtx[mg][0] / ms_upem
        if abs(ratio - 1.0) < 0.02:
            target = full
        elif abs(ratio - 0.5) < 0.02:
            target = half
        else:
            skipped += 1                       # 非 1/2 比例的字符不强行改
            continue
        adv, lsb = hmtx[gname]
        if adv != target:
            if target == full:
                fixed_full += 1
            else:
                fixed_half += 1
            hmtx[gname] = (target, lsb)

    # 2) .notdef 全角
    if ".notdef" in font.getGlyphOrder():
        adv, lsb = hmtx[".notdef"]
        hmtx[".notdef"] = (full, lsb)
        notdef_fixed = adv != full
    else:
        notdef_fixed = False

    # 3) 子集化（丢弃全部 layout 特性 → 无 kerning，advance 严格等宽）
    opts = subset.Options()
    opts.layout_features = []
    opts.name_IDs = ["*"]
    opts.name_legacy = True
    opts.name_languages = ["*"]
    opts.notdef_glyph = True
    opts.notdef_outline = True
    opts.recommended_glyphs = True
    opts.symbol_cmap = True
    opts.drop_tables += ["BASE", "GDEF", "GPOS", "GSUB", "DSIG"]
    sub = subset.Subsetter(options=opts)
    sub.populate(text=charset)
    sub.subset(font)
    for tag in ("BASE", "GDEF", "GPOS", "GSUB"):
        if tag in font:
            del font[tag]

    # 4) 改名（OFL：修改版改名，版权/许可声明保留）
    name_table = font["name"]
    new_names = {
        1: FAMILY, 16: FAMILY,
        2: "Regular", 17: "Regular",
        4: FAMILY,
        6: PS_NAME,
        3: VERSION_NUM + ";GEMONO;" + PS_NAME,
        5: VERSION,
    }
    for rec in list(name_table.names):
        if rec.nameID in REPLACE_NAME_IDS:
            name_table.removeNames(nameID=rec.nameID)
    for name_id, value in new_names.items():
        name_table.setName(value, name_id, 3, 1, 0x409)     # Windows Unicode BMP
        name_table.setName(value, name_id, 1, 0, 0)         # Mac Roman

    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    font.save(args.out)

    # 5) 自检
    check = TTFont(args.out)
    c2, h2 = check.getBestCmap(), check["hmtx"]
    hhea = check["hhea"]
    missing = [c for c in charset if ord(c) not in c2]
    import unicodedata
    bad = []
    for ch in charset:
        g = c2.get(ord(ch))
        if g is None:
            continue
        adv = h2[g][0]
        if adv in (half, full):
            continue
        # 零宽字符合法：Cf（格式控制符/不可见运算符）与 Mn（组合记号，如 CJK 声调符）
        if adv == 0 and unicodedata.category(ch) in ("Cf", "Mn", "Me"):
            continue
        bad.append("U+%04X=%d" % (ord(ch), adv))
    report = {
        "out": os.path.abspath(args.out),
        "bytes": os.path.getsize(args.out),
        "upem": check["head"].unitsPerEm,
        "hhea_asc": hhea.ascent,
        "hhea_desc": hhea.descent,
        "lineGap": hhea.lineGap,
        "font_version": VERSION,
        "charset": len(charset),
        "cmap": len(c2),
        "missing": len(missing),
        "missing_chars": "".join(missing),
        "blocks": block_coverage(cmap, c2),
        "excluded_codepoints": ["U+%04X" % cp for cp in sorted(EXCLUDED_CODEPOINTS)],
        "advance_fixed_full": fixed_full,
        "advance_fixed_half": fixed_half,
        "advance_skipped_nonbinary": skipped,
        "advance_native_kept": kept,
        "notdef_full_width": notdef_fixed,
        "bad_advances": bad[:20],
        "bad_advance_count": len(bad),
        "tables": sorted(check.keys()),
        "name": {str(r.nameID): r.toUnicode()[:60] for r in check["name"].names if r.nameID in (1, 4, 5, 6, 13)},
    }
    if args.report:
        artifact_dir = os.path.dirname(os.path.abspath(args.report))
        os.makedirs(artifact_dir, exist_ok=True)
        charset_txt = os.path.join(artifact_dir, "charset.txt")
        with open(charset_txt, "w", encoding="utf-8", newline="") as fh:
            fh.write(charset)
        missing_txt = os.path.join(artifact_dir, "charset_missing.txt")
        with open(missing_txt, "w", encoding="utf-8", newline="") as fh:
            fh.write("".join(missing))
        report["charset_txt"] = charset_txt
        report["charset_missing_txt"] = missing_txt
    print(json.dumps(report, ensure_ascii=False, indent=1))
    if args.report:
        with open(args.report, "w", encoding="utf-8") as fh:
            json.dump(report, fh, ensure_ascii=False, indent=1)
    return 0 if not bad else 1


if __name__ == "__main__":
    sys.exit(main())
