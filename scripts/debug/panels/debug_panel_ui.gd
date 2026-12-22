extends VBoxContainer
## UI 位置和尺寸面板。
##
## 选中节点树后，在游戏窗口高亮，并显示只读属性，支持复制数值。[br]
## 节点树来自 DebugSystem.ui_nodes()，排除调试窗口自身。[br]
## 高亮层由本面板懒创建，结构是 CanvasLayer(layer=101) 加 [DebugHighlight]，挂在根窗口上。

signal status_changed(text: String)

const HIGHLIGHT_LAYER := 101

var _tree: Tree
var _info: Label
var _copy_button: Button
var _scene_root: Window
var _highlight_layer: CanvasLayer
var _highlight: DebugHighlight
var _nodes: Array[Dictionary] = []
var _selected: Dictionary = {}
var _refresh_guard := false


func _ready() -> void:
	name = "UI"
	# 高亮要画在游戏主窗口上（调试窗口是另一个 Window，不能画在那里）。
	_scene_root = get_tree().root as Window
	_build_ui()
	refresh()


func _build_ui() -> void:
	var top_row := HBoxContainer.new()
	add_child(top_row)
	var refresh_button := Button.new()
	refresh_button.text = "刷新节点树"
	refresh_button.pressed.connect(refresh)
	top_row.add_child(refresh_button)
	_copy_button = Button.new()
	_copy_button.text = "复制数值"
	_copy_button.pressed.connect(_on_copy_pressed)
	top_row.add_child(_copy_button)

	_tree = Tree.new()
	_tree.columns = 1
	_tree.hide_root = true
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.item_selected.connect(_on_item_selected)
	add_child(_tree)

	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(0, 180)
	add_child(_info)


## 从 [method DebugSystem.ui_nodes] 重建节点树，清掉当前选中项与高亮。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var window: Variant = preload("res://scripts/debug/debug_window.tscn").instantiate()
## add_child(window)
## var panel: Variant = window.panel_at(3)
## panel.refresh()
## [/codeblock]
func refresh() -> void:
	if _tree == null:
		return
	var system := EraApp.debug_system
	if system == null:
		return
	_refresh_guard = true
	_nodes = system.ui_nodes()
	_tree.clear()
	var root := _tree.create_item()
	var items: Array[TreeItem] = []
	for index in _nodes.size():
		var node_info: Dictionary = _nodes[index]
		var depth := int(node_info.get("depth", 0))
		var item: TreeItem = null
		if depth == 0:
			item = _tree.create_item(root)
			items.append(item)
		else:
			var parent: TreeItem = null
			for candidate in items:
				if int(candidate.get_metadata(0).get("depth", -1)) == depth - 1:
					parent = candidate
			if parent == null:
				parent = root
			item = _tree.create_item(parent)
			item.set_metadata(0, {"depth": depth})
			items.append(item)
		item.set_metadata(0, {"depth": depth, "index": index})
		item.set_text(0, "%s — %s" % [node_info.get("name", ""), node_info.get("class", "")])
	_refresh_guard = false
	_selected = {}
	_info.text = "选中一个节点查看位置/尺寸"
	if _highlight != null:
		_highlight.set_target(null)


func _on_item_selected() -> void:
	if _refresh_guard or _tree == null:
		return
	var item := _tree.get_selected()
	if item == null:
		return
	var meta: Variant = item.get_metadata(0)
	if not (meta is Dictionary) or not (meta as Dictionary).has("index"):
		return
	var index := int(meta.get("index", -1))
	if index < 0 or index >= _nodes.size():
		return
	_selected = _nodes[index]
	_info.text = _describe(_selected)
	_update_highlight()


func _describe(node_info: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("path: %s" % node_info.get("path", ""))
	lines.append("class: %s" % node_info.get("class", ""))
	var control: Variant = node_info.get("control", null)
	if control is Control and is_instance_valid(control):
		var target := control as Control
		lines.append("position: %s" % str(target.position))
		lines.append("size: %s" % str(target.size))
		lines.append("global_position: %s" % str(target.global_position))
		lines.append("global_rect: %s" % str(target.get_global_rect()))
		lines.append("anchors: left=%.2f top=%.2f right=%.2f bottom=%.2f" % [
			target.anchor_left, target.anchor_top, target.anchor_right, target.anchor_bottom
		])
		lines.append("offsets: %s" % str(target.offset_left) + " / " + str(target.offset_top) + " / " + str(target.offset_right) + " / " + str(target.offset_bottom))
		lines.append("custom_minimum_size: %s" % str(target.custom_minimum_size))
		lines.append("visible: %s" % str(target.visible))
	else:
		lines.append("（不是 Control 节点：只显示类名，无法看 rect）")
	return "\n".join(lines)


func _ensure_highlight() -> void:
	if _highlight != null and is_instance_valid(_highlight):
		return
	if _scene_root == null:
		return
	_highlight_layer = CanvasLayer.new()
	_highlight_layer.name = "DebugHighlightLayer"
	_highlight_layer.layer = HIGHLIGHT_LAYER
	_scene_root.add_child(_highlight_layer)
	_highlight = DebugHighlight.new()
	_highlight.name = "DebugHighlight"
	_highlight_layer.add_child(_highlight)


func _update_highlight() -> void:
	_ensure_highlight()
	if _highlight == null:
		return
	var control: Variant = _selected.get("control", null)
	if control is Control and is_instance_valid(control):
		_highlight.set_target(control as Control)
	else:
		_highlight.set_target(null)


func _on_copy_pressed() -> void:
	if _selected.is_empty():
		status_changed.emit("先选一个节点")
		return
	DisplayServer.clipboard_set(_describe(_selected))
	status_changed.emit("已复制节点数值到剪贴板")


# ---------- 测试访问器 ----------

## 取 UI 节点树，供测试访问。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var window: Variant = preload("res://scripts/debug/debug_window.tscn").instantiate()
## add_child(window)
## var panel: Variant = window.panel_at(3)
## var tree: Tree = panel.nodes_tree()
## [/codeblock]
func nodes_tree() -> Tree:
	return _tree


## 取节点信息标签，供测试访问。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var window: Variant = preload("res://scripts/debug/debug_window.tscn").instantiate()
## add_child(window)
## var panel: Variant = window.panel_at(3)
## var info: Label = panel.info_label()
## [/codeblock]
func info_label() -> Label:
	return _info
