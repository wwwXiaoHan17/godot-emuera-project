# GEMono SC：项目定制字体（构建与契约）

本目录是 **GEMono SC** 的可复现构建工具链。产物是 `assets/fonts/GEMono-SC.ttf`，
项目主题 `assets/themes/era_theme.tres` 以 `ext_resource` 直接引用它（`default_font`），
`allow_system_fallback=false` 设在 `.import` 上（不是主题、也不是 .import 之外的任何地方）。

## 为什么要有这个字体

主题原来内嵌 **MS Gothic**：`upem 256 / asc 220 / desc -36`，16px 字号下行高 17px。
但它只覆盖 GB2312 的 66.4%（6763 字里缺 2275，连「查」「测」「说」都没有）。
缺字时 Godot 走**系统回退**，而一行的行高 =

    max(该行用到的所有字体的 ascent) + max(所有字体的 descent)

微软雅黑是 17+5，于是任何含缺字的 Label/Button 最小高度从 **17px 跳到 22px**，
在 `VBoxContainer` 里一行变高就把下面所有行整体推下去。

**GEMono SC** 换掉了字形来源：**EraMono SC（等距时代黑体 SC，Ele / era-electron 的默认字体，
SIL OFL 1.1，源自 Sarasa Gothic 血统，50170 字，GB2312 100%）**。
MS Gothic **只作 advance 语义基准**（度量参考），**不复制任何字形轮廓**（微软专有授权）。

## 不变量（度量契约，`tests/check_font_contract.tscn` 守卫）

| 项 | 值 |
|---|---|
| upem | 1000 |
| hhea asc / desc | 880 / -400（保持 EraMono 原生，**不做固定行高**） |
| Godot 实测行高 @16px | **22px**（asc 15 + desc 7） |
| 半角 advance | 500（@16px = **8px**） |
| 全角 advance | 1000（@16px = **16px**） |
| layout 表 | 已丢弃 GPOS/GSUB/BASE/GDEF → **无 kerning**，advance 严格等宽 |
| .notdef | 全角 advance（1000），缺字占满一格不发散（斜纹框） |
| allow_system_fallback | **false**（设在 `GEMono-SC.ttf.import` 的导入参数上；主题经 `ext_resource` 引用同一个 FontFile） |
| 字符集 | ASCII + GB2312 全集 + 标点/假名/全角区段 + 34 个符号/图形区段，共 **10,811** 字 |
| 实有字形 | **10,370**；缺 **441** 个（310 个历史区段缺口 + 131 个 U+2B00–2BFF 整段声明缺口，见 `charset_missing.txt`） |
| 文件体积 | **2.26 MB**（2,372,008 B；旧版 2.04 MB） |

> 行高从 17px 变成 22px 是 2026-11-03 的**有意识决策**：不做固定行高，保留字体原生高度。
> 若将来要 17px：给 `rebuild_font.py` 加一段「hhea/OS2 垂直度量补丁」（asc 875 / desc -187，
> upem 1000），已实测 Godot 会回到 17px；但必须同步复核所有依赖行数的校验场景。

## 字符集策略（2026-11-23 起）

`rebuild_font.py` 顶部用三张表声明字符集，避免「临时补几个字」散落在代码里：

| 常量 | 语义 | 当前内容 |
|---|---|---|
| `DECLARED_BLOCKS` | **整段声明、缺字记账**：整段纳入字符集，源字体没有的码点进 `charset_missing.txt` | U+2B00–2BFF（Miscellaneous Symbols and Arrows，256 码点 / 源字体实有 125） |
| `PRESENT_BLOCKS` | **只收源字体实有字形**：源字体没字形就不进字符集、也不进缺字账本 | 33 个符号/图形/标点区段（数学运算符、杂项技术、字母式符号、数字形式、补充标点、盲文、几何扩展、emoji 等，见 `build_report.json` 的 `blocks`） |
| `EXCLUDED_CODEPOINTS` | 永不纳入 | U+2E3A / U+2E3B（two-/three-em dash，advance 2000/3000，超出 `{500,1000}` 契约） |

两种模式的分工：

- **整段声明**的区段即使源字体缺字也记账 —— 上游 EraMono 升级后重建即自动受益；
- **只收实有**的区段保证「缺字清单」不被大量根本不存在的码点淹没（若 34 个区段全部整段
  声明，缺字会从 441 涨到 3,532，其中 3,222 条是字体根本不存在的图形区码点）。

起因：2026-11-23 标题屏的 `⬡`（U+2B21）显示成斜纹缺字框。根因不是「缺字」，而是
U+2B00–2BFF 这一区**根本不在旧字符集里** —— 它既不在 `charset.txt`，也不在
`charset_missing.txt`。因此除了补区段，还加了构建期扫描 `scan_charset.py`。

## 与 MS Gothic 的差异（advance 语义修正）

逐字符对比 MS Gothic 的 `hmtx / upem` 比例后修正：

- **179** 个字符由半角改全角、**157** 个由全角改半角（旧版 156 / 145；2026-11-23 新增区段里
  又有 23 / 12 个字符被修正）；
- **1** 个字符比例不是 1/2（`⅒` U+2152，MS Gothic 为 0.918），保留 EraMono 原生半角 500；
- 2026-11-05 追加：`∬`（U+222C）、`卍`（U+534D）改为全角，`·`（U+00B7）保持半角
  （EraMono 有字形、MS Gothic 有度量；eraTW 彩色地图会用到前两个）；
- 框线 `┏━┃`、块元素 `█░▓`、常用箭头 `→←↑↓`、`①★☆♪` 本来就一致，未改动。

## 重建

素材（都不入库）：

1. `EraMono SC.ttf`：era-electron 仓库 `src/assets/fonts/EraMono SC.ttf`
2. `MS Gothic.ttf`：advance 基准，Windows 自带，**本地自备（不入库）**

```bash
pip install fonttools
python tools/font/rebuild_font.py \
  --src "路径/EraMono SC.ttf" \
  --ms  "路径/MS Gothic.ttf" \
  --out "assets/fonts/GEMono-SC.ttf" \
  --report "tools/font/build_report.json"
```

脚本会同时写出 `charset.txt`（完整字符集）、`charset_missing.txt`（缺字清单）与
`build_report.json`（自检报告：逐区段覆盖统计、缺字清单、advance 修正计数、行高等）。
自检要求：字符集内所有实有字符 advance ∈ {500, 1000}（零宽格式字符 `Cf/Mn/Me` 除外）。

**重建后必须让 Godot 重新导入**，否则运行时还是旧字体（`.import` 的 `fontdata` 缓存）：

```bash
godot --headless --path . --import
```

## 主题引用

主题 `assets/themes/era_theme.tres` 现在是 `ext_resource` 引用 `GEMono-SC.ttf` +
`default_font = ExtResource(...)`，**不需要**再跑 `embed_theme_font.py` 重嵌
（那是旧「内嵌 FontFile 子资源」方案的脚本，保留仅为历史复现）。

## 校验

```bash
# 1) 度量契约：字体身份 / 系统回退关闭 / 行高 22px / 逐字 advance ∈ {8,16} / 缺字清单逐字相等 / 无 kerning
godot --headless --path . res://tests/check_font_contract.tscn

# 2) 字符集外字符扫描：扫 production 文案里不在 charset.txt 的字符（命中退出码 1）
python tools/font/scan_charset.py
```

- `scan_charset.py` 默认扫 `game/`、`scripts/` 下的 `.gd/.tscn/.tres/.erb`，跳过注释行；
  可用 `--roots` / `--charset` / `--quiet` 调整。
- 运行期还有 `scripts/engine/ui/font_guard.gd`：文字进入行部件时检查主题字体缺字，
  同一码点整局只报一次；告警文案区分「不在字符集内」与「字符集已声明但源字体缺字」。

## 授权

修改版按 SIL OFL 1.1 分发，**已改名**（GE Mono SC / GEMonoSC-Regular），
不使用任何 Reserved Font Name（`Source` 是 Adobe 的上游 RFN，同样未使用）。
许可全文与上游版权声明见 `assets/fonts/LICENSE-GEMono-SC.txt`。
字体 name 表里的上游版权/许可字段保持原样。
