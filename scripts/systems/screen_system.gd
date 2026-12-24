class_name ScreenSystem
extends AbstractSystem
## 文字屏幕系统。
##
## 挂在 QFramework 的 System 层，负责常驻文字流界面与输入等待。[br]
## 界面用 FluentUI builder 搭建后经 [method append] 上屏，再用 [method wait_input] 或 [method wait_key] 等玩家操作。

const NAME: String = "ScreenSystem"

const PALETTE := preload("res://scripts/engine/ui/palette.tres")
const LAYER_INDEX: int = 100
const MAX_ROWS: int = 500
const INERT_MODULATE := Color(1, 1, 1, 0.45)

signal _picked(id: int)
signal _key_pressed

var _rows: VBoxContainer
var _scroll: ScrollContainer
var _active_buttons: Dictionary = {}
var _input_active: bool = false
var _waiting_key: bool = false
var _scroll_queued: bool = false


func get_system_name() -> String:
	return NAME


func init() -> void:
	var layer := CanvasLayer.new()
	layer.name = "ScreenLayer"
	layer.layer = LAYER_INDEX
	add_child(layer)

	var root := Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var background := ColorRect.new()
	background.name = "Background"
	background.color = Color.BLACK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(background)

	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(margin)

	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(_scroll)

	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_rows)


## 把 FluentUI builder 建出的节点追加到文字流末尾并滚到底，返回该节点。
##
## [param builder]： 要提交的 builder，例如 [code]FluentUI.label().text("你好")[/code]。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## screen.append(FluentUI.label().text("你好"))
## screen.append(FluentUI.button().text("确定").option(0))
## [/codeblock]
func append(builder: AbstractViewBuilder) -> Control:
	if builder == null:
		return null
	var node := builder.build() as Control
	if node == null:
		return null
	_rows.add_child(node)
	while _rows.get_child_count() > MAX_ROWS:
		var oldest := _rows.get_child(0)
		_rows.remove_child(oldest)
		oldest.queue_free()
	_request_scroll()
	return node


## 清空文字流并回到顶部，不清理调用方自行管理的协程。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## screen.clear()
## [/codeblock]
func clear() -> void:
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_scroll.scroll_vertical = 0


## 等玩家点击动作按钮或按数字键，返回选中的编号。结束后本轮按钮全部失效变灰。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var picked: int = await screen.wait_input()
## [/codeblock]
func wait_input() -> int:
	_active_buttons.clear()
	_collect_option_buttons(_rows, _active_buttons)
	_input_active = true
	var picked: int = await _picked
	_input_active = false
	_make_round_buttons_inert()
	_active_buttons.clear()
	return picked


## 等任意按键或鼠标左键点击。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## await screen.wait_key()
## [/codeblock]
func wait_key() -> void:
	if _waiting_key:
		return
	_waiting_key = true
	await _key_pressed
	_waiting_key = false


## 当前屏幕行数。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## print(screen.get_row_count())
## [/codeblock]
func get_row_count() -> int:
	return _rows.get_child_count() if _rows != null else 0


## 文字行容器节点，测试和外部检查界面时使用。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var container := screen.get_row_container()
## [/codeblock]
func get_row_container() -> VBoxContainer:
	return _rows


func _collect_option_buttons(node: Node, out: Dictionary) -> void:
	if node == null:
		return
	if node is BaseButton and node.has_meta(FluentButtonBuilder.OPTION_META):
		var button: BaseButton = node
		var id := int(button.get_meta(FluentButtonBuilder.OPTION_META))
		if not out.has(id):
			out[id] = []
		if not out[id].has(button):
			out[id].append(button)
		var cb := _choose.bind(id)
		if not button.pressed.is_connected(cb):
			button.pressed.connect(cb)
	for child in node.get_children():
		_collect_option_buttons(child, out)


func _choose(id: int) -> void:
	if not _input_active or not _active_buttons.has(id):
		return
	for button in _active_buttons[id]:
		if is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled:
			_picked.emit(id)
			return


func _make_round_buttons_inert() -> void:
	var seen := {}
	for id in _active_buttons:
		for button in _active_buttons[id]:
			if not is_instance_valid(button) or seen.has(button.get_instance_id()):
				continue
			seen[button.get_instance_id()] = true
			button.disabled = true
			button.modulate = INERT_MODULATE


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key := (event as InputEventKey).keycode
	if _input_active:
		var digit := -1
		if key >= KEY_0 and key <= KEY_9:
			digit = key - KEY_0
		elif key >= KEY_KP_0 and key <= KEY_KP_9:
			digit = key - KEY_KP_0
		if digit >= 0:
			_choose(digit)
			get_viewport().set_input_as_handled()
	elif _waiting_key:
		_resolve_key()
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not _waiting_key or not (event is InputEventMouseButton):
		return
	var mouse := event as InputEventMouseButton
	if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		_resolve_key()


func _resolve_key() -> void:
	if not _waiting_key:
		return
	_key_pressed.emit()


func _request_scroll() -> void:
	if _scroll_queued:
		return
	_scroll_queued = true
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(_scroll) and is_instance_valid(_rows):
		_scroll.scroll_vertical = maxi(0, int(_rows.size.y - _scroll.size.y))
	_scroll_queued = false
