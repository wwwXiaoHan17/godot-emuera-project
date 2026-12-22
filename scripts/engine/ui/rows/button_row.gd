extends Button
## 一行按钮。
## 
## 属于 UI 行部件。
## 
## 显示一行可点的选项，文字自动带上 [code][编号] [/code] 前缀。
## 
## 交互只通过 [signal picked] 交给引擎，本部件不认识游戏状态。[br]
## 按钮不抢键盘焦点，避免空格和回车被按钮吃掉。键盘选择由引擎统一处理。
## 
## 实现了按钮协议：[method era_button_id] 让引擎按编号登记，[method is_button_active] 判断这一轮参不参与。

signal picked(id: int)

const FontGuard := preload("res://scripts/engine/ui/font_guard.gd")

var _id: int = -1


func _ready() -> void:
	pressed.connect(_on_pressed)


## 设置按钮文字、编号和对齐方式。
## 
## [param text]： 按钮文字，带编号时显示成 [code][编号] 文字[/code]。
## 
## [param id]： 按钮编号，[signal picked] 会把它交回引擎。
## 
## [param align]： 直接用 Godot 的 [enum HorizontalAlignment]。
## 
## [param hide_number]： 为 true 时只显示文字，不带 [code][编号] [/code] 前缀。编号照常参与 input。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## const BUTTON_ROW_SCENE := preload("res://scripts/engine/ui/rows/button_row.tscn")
## var row: Variant = BUTTON_ROW_SCENE.instantiate()
## add_child(row)
## row.setup("打招呼", 1, HORIZONTAL_ALIGNMENT_LEFT)
## [/codeblock]
func setup(
	text: String,
	id: int,
	align: HorizontalAlignment,
	hide_number: bool = false
) -> void:
	FontGuard.check(self, text)
	_id = id
	self.flat = true
	if hide_number:
		self.text = text
	else:
		self.text = "[%d] %s" % [id, text]
	self.alignment = align


## 这个按钮的编号。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var id: int = row.era_button_id()
## [/codeblock]
func era_button_id() -> int:
	return _id


## 这个按钮这一轮参不参与 [method Era.input]。
## 
## [param id]： 正在询问的按钮编号。
## 
## 隐藏的容器里的按钮、被禁用的按钮都不参与。[br]
## 数字键选按钮时由引擎逐个询问。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var active: bool = row.is_button_active(1)
## [/codeblock]
func is_button_active(id: int) -> bool:
	return id == _id and is_visible_in_tree() and not disabled


## 灰显或恢复，供容器句柄 API 使用。
## 
## [param value]： 为 [code]true[/code] 时灰显。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## row.era_set_disabled(true)
## [/codeblock]
func era_set_disabled(value: bool) -> void:
	disabled = value


## 让按钮失效，进下一屏时由引擎调用。
## 
## 按钮还能看见，但不能再点，颜色会变暗。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## row.make_inert()
## [/codeblock]
func make_inert() -> void:
	disabled = true
	modulate = Color(1, 1, 1, 0.45)


func _on_pressed() -> void:
	picked.emit(_id)
