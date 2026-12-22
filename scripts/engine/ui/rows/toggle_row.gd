extends Button
## 一个可切换的选择项。
## 
## 属于 UI 行部件。
## 
## 选中时用青色，未选时用白色，禁用时用灰色，灰色点击无效。[br]
## 点击只切换自己，不让 [method Era.input] 返回。[br]
## 信号名带 era_ 前缀，避开 [BaseButton] 自带的 [code]toggled[/code] 信号。

signal era_toggled(id: int, selected: bool)

const PALETTE_PATH := "res://scripts/engine/ui/era_palette.tres"
const FontGuard := preload("res://scripts/engine/ui/font_guard.gd")
const FALLBACK_COLOR := Color(0.78, 0.78, 0.78)

var _id := -1
var _selected := false
var _disabled := false
var _palette: EraPalette


func _ready() -> void:
	if not pressed.is_connected(_on_pressed):
		pressed.connect(_on_pressed)


## 设置选择项的文字、编号、初始选中状态与是否禁用。
## 
## [param text]： 选择项文字。
## 
## [param id]： 选择项编号。
## 
## [param selected]： 初始是否选中。
## 
## [param disabled]： 是否禁用。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## const TOGGLE_ROW_SCENE := preload("res://scripts/engine/ui/rows/toggle_row.tscn")
## var row: Variant = TOGGLE_ROW_SCENE.instantiate()
## add_child(row)
## row.setup("选项", 1, true, false)
## [/codeblock]
func setup(text: String, id: int, selected: bool, disabled: bool) -> void:
	FontGuard.check(self, text)
	_id = id
	_selected = selected
	_disabled = disabled
	flat = true
	focus_mode = Control.FOCUS_NONE
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	self.text = text
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _palette == null:
		_palette = load(PALETTE_PATH) as EraPalette
	if not pressed.is_connected(_on_pressed):
		pressed.connect(_on_pressed)
	_refresh()


## 这个选择项的编号。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var id: int = row.era_toggle_id()
## [/codeblock]
func era_toggle_id() -> int:
	return _id


## 这个选择项是不是选中状态。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var on: bool = row.is_selected()
## [/codeblock]
func is_selected() -> bool:
	return _selected


## 代码里直接改选中状态，不会发出 [signal toggled] 信号。
## 
## [param selected]： 目标选中状态。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## row.era_set_selected(true)
## [/codeblock]
func era_set_selected(selected: bool) -> void:
	_selected = selected
	_refresh()


## 灰显或恢复，禁用期间点击无效。
## 
## [param disabled]： 为 [code]true[/code] 时灰显。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## row.era_set_disabled(true)
## [/codeblock]
func era_set_disabled(disabled: bool) -> void:
	_disabled = disabled
	_refresh()


## 让选择项失效，进下一屏时由引擎调用。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## row.make_inert()
## [/codeblock]
func make_inert() -> void:
	disabled = true
	modulate = Color(1, 1, 1, 0.45)


func _on_pressed() -> void:
	if _disabled:
		return
	_selected = not _selected
	_refresh()
	era_toggled.emit(_id, _selected)


func _refresh() -> void:
	disabled = _disabled
	var palette := _palette
	var normal := palette.normal if palette != null else FALLBACK_COLOR
	var accent := palette.accent if palette != null else FALLBACK_COLOR
	var dim := palette.dim if palette != null else FALLBACK_COLOR
	if _disabled:
		add_theme_color_override("font_color", dim)
	elif _selected:
		add_theme_color_override("font_color", accent)
	else:
		add_theme_color_override("font_color", normal)
