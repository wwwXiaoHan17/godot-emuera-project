extends Label
## 一行分割线。
## 
## 属于 UI 行部件。
## 
## 重复次数按本节点的实际宽度自己算，窗口缩放时跟着重算。[br]
## 拿不到字体或宽度时退回 144。
## 
## 带标题或更花哨的分割线，由内容脚本自己拼字符串用 [code]Era.text()[/code] 输出。

const RULE_PADDING := 16.0
const FALLBACK_COUNT := 144

var _char := "╍"


## 设置分割线用的符号，重复次数按节点宽度自动算。
## 
## [param char]： 用来重复的符号，例如 [code]╍[/code] 或 [code]■[/code]。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## const RULE_ROW_SCENE := preload("res://scripts/engine/ui/rows/rule_row.tscn")
## var row: Variant = RULE_ROW_SCENE.instantiate()
## add_child(row)
## row.setup("■")
## [/codeblock]
func setup(char: String) -> void:
	_char = char
	_refresh()
	if not resized.is_connected(_refresh):
		resized.connect(_refresh)


## 现在这一行用到的符号，校验场景用。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var char: String = row.rule_char()
## [/codeblock]
func rule_char() -> String:
	return _char


func _refresh() -> void:
	text = _char.repeat(_count())


func _count() -> int:
	if _char.is_empty():
		return 0
	var font: Font = get_theme_default_font()
	if font == null or size.x <= 0.0:
		return FALLBACK_COUNT
	var char_width := font.get_string_size(
		_char, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_default_font_size()
	).x
	if char_width <= 0.0:
		return FALLBACK_COUNT
	var usable := maxf(size.x - RULE_PADDING, char_width)
	return maxi(1, int(floor(usable / char_width)))
