extends Node
## 主题字体缺字告警。
##
## 属于 UI 辅助脚本，由行部件 preload 后调用静态方法。
##
## GEMono SC 和主题字体关闭了系统回退。缺字时直接画 .notdef 方块，行高不变，[br]
## 但不会报错。本守卫在文字进入行部件时检查一遍，缺字用 push_warning 报出码点，[br]
## 同一码点整局只报一次，避免刷屏。
##
## 自 2026-11-23 起，提示分两种原因。[br]
## 一是不在字符集内，需要补进 tools/font/rebuild_font.py 的 DECLARED_BLOCKS 或[br]
## PRESENT_BLOCKS 再重建字体。[br]
## 二是字符集已声明但源字体没字形，见 tools/font/charset_missing.txt。
##
## 用法如下，在行部件里写：
## [codeblock]
## const FontGuard := preload("res://scripts/engine/ui/font_guard.gd")
## FontGuard.check(self, text)
## [/codeblock]

## 已告警过的码点，避免重复。
static var _warned: Dictionary = {}

## 字符集文件的路径，也是字符集的真源。读取是懒加载，读不到时退化为原因未知的提示，不阻断游戏。
const CHARSET_PATH := "res://tools/font/charset.txt"
static var _charset: Dictionary = {}
static var _charset_loaded := false

## 这些是不可见或格式类字符，缺字形也不影响阅读，不告警。
const _INVISIBLE_RANGES := [
	Vector2i(0x200B, 0x200F),
	Vector2i(0x2028, 0x202F),
	Vector2i(0x2060, 0x206F),
	Vector2i(0xFE00, 0xFE0F),
	Vector2i(0xFEFF, 0xFEFF),
]


## 检查一段文字里有没有主题字体缺的字形，缺字时用 [code]push_warning[/code] 报出码点。
##
## 同一码点整局只报一次，不可见字符不检查。
##
## [param source]： 任意一个能拿到主题字体的 [Control]。
##
## [param text]： 要检查的文字。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## const FontGuard := preload("res://scripts/engine/ui/font_guard.gd")
## var label := Label.new()
## add_child(label)
## FontGuard.check(label, "你好")
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： [param source] 不在场景树里时直接返回，主题上下文不完整会误报，所以要在入树之后调用。[/i][/color]
static func check(source: Control, text: String) -> void:
	if text.is_empty() or not source.is_inside_tree():
		return      # 不在树里时主题上下文不完整，拿到的是引擎默认字体，会误报
	var font: Font = source.get_theme_default_font()
	if font == null:
		return
	for i in text.length():
		var cp: int = text.unicode_at(i)
		if cp < 0x20 or _warned.has(cp) or _is_invisible(cp):
			continue
		if font.has_char(cp):
			continue
		_warned[cp] = true
		push_warning(_describe_missing(cp))


## 拼告警文案，能分清「不在字符集内」和「字符集已声明但源字体缺字」两种情况。
static func _describe_missing(cp: int) -> String:
	var where := "U+%04X「%s」" % [cp, String.chr(cp)]
	_ensure_charset_loaded()
	if _charset.is_empty():
		return "FONT_GLYPH_MISSING %s：主题字体没有这个字形，会显示缺字方块（读不到 %s，无法区分原因）" % [where, CHARSET_PATH]
	if _charset.has(cp):
		return "FONT_GLYPH_MISSING %s：字符集已声明但源字体没有字形，会显示缺字方块（见 tools/font/charset_missing.txt）" % where
	return "FONT_GLYPH_MISSING %s：不在字符集内，会显示缺字方块（新符号需补进 tools/font/rebuild_font.py 的 BLOCKS 并重建字体）" % where


static func _ensure_charset_loaded() -> void:
	if _charset_loaded:
		return
	_charset_loaded = true
	var text := FileAccess.get_file_as_string(CHARSET_PATH)
	for i in text.length():
		_charset[text.unicode_at(i)] = true


static func _is_invisible(cp: int) -> bool:
	for r in _INVISIBLE_RANGES:
		if cp >= r.x and cp <= r.y:
			return true
	return false
