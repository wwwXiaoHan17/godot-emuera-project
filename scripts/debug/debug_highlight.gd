class_name DebugHighlight
extends Control
## 游戏窗口里的选中高亮：画在 Era 层之上的半透明边框。
##
## 由 UI 调试面板创建并设置目标控件；调试窗口关闭或没有目标时自动隐藏。

## 边框颜色 / 填充颜色。
const BORDER_COLOR := Color(1.0, 0.45, 0.2, 0.95)
const FILL_COLOR := Color(1.0, 0.45, 0.2, 0.15)
const BORDER_WIDTH := 2.0

var target: Control = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(true)
	visible = false


## 设置要高亮的控件。
##
## [param control]： 目标控件，传 [code]null[/code] 取消高亮。
##
## 目标不可见或已经失效时，高亮层会自动隐藏。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var highlight := DebugHighlight.new()
## add_child(highlight)
## var button := Button.new()
## add_child(button)
## highlight.set_target(button)
## [/codeblock]
func set_target(control: Control) -> void:
	target = control
	visible = control != null and is_instance_valid(control)


func _process(_delta: float) -> void:
	if target == null or not is_instance_valid(target) or not target.is_visible_in_tree():
		visible = false
		return
	visible = true
	queue_redraw()


func _draw() -> void:
	if target == null or not is_instance_valid(target):
		return
	var rect := target.get_global_rect()
	draw_rect(rect, FILL_COLOR, true)
	draw_rect(rect, BORDER_COLOR, false, BORDER_WIDTH)
