extends MarginContainer
## 一行文字。
## 
## 属于 UI 行部件。
## 
## 不含 BBCode 标签时使用 [code]Label[/code]。
## 
## 含 BBCode 标签时自动切换到 [code]RichTextLabel[/code]，它支持行内颜色。
## 
## 引擎通过 [method setup] 设置内容、颜色与对齐方式。[br]
## [method setup] 可能在节点进树之前调用，所以子节点用 [method _ensure_nodes] 现取。
## 
## 本部件不认识游戏状态。

const FontGuard := preload("res://scripts/engine/ui/font_guard.gd")

var _label: Label
var _rich: RichTextLabel


func _ready() -> void:
	_ensure_nodes()


## 设置这一行的文字、颜色和对齐方式。
## 
## [param text]： 这一行要显示的文字，含 [code][[/code] 时用 [code]RichTextLabel[/code]，否则用 [code]Label[/code]。
## 
## [param color]： 整行文字颜色，取自调色板。
## 
## [param align]： 直接用 Godot 的 [enum HorizontalAlignment]。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## const TEXT_ROW_SCENE := preload("res://scripts/engine/ui/rows/text_row.tscn")
## var row: Variant = TEXT_ROW_SCENE.instantiate()
## add_child(row)
## row.setup("你好", Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
## [/codeblock]
func setup(text: String, color: Color, align: HorizontalAlignment) -> void:
	_ensure_nodes()
	if _label == null or _rich == null:
		return
	FontGuard.check(self, text)
	var has_bbcode := text.contains("[")
	_label.visible = not has_bbcode
	_rich.visible = has_bbcode
	if has_bbcode:
		_rich.text = _with_align(text, align)
		_rich.add_theme_color_override("default_color", color)
	else:
		_label.text = text
		_label.horizontal_alignment = align
		_label.add_theme_color_override("font_color", color)


## 现在这一行显示的文字，校验场景用。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var text: String = row.text_value()
## [/codeblock]
func text_value() -> String:
	_ensure_nodes()
	if _rich != null and _rich.visible:
		return _rich.text
	if _label != null:
		return _label.text
	return ""


func _ensure_nodes() -> void:
	if _label == null and has_node("Label"):
		_label = $Label
		_rich = $RichTextLabel


## RichTextLabel 没有 [code]horizontal_alignment[/code] 属性，改用 BBCode 标签包一层。
func _with_align(text: String, align: HorizontalAlignment) -> String:
	match align:
		HORIZONTAL_ALIGNMENT_CENTER:
			return "[center]%s[/center]" % text
		HORIZONTAL_ALIGNMENT_RIGHT:
			return "[right]%s[/right]" % text
		_:
			return text
