extends VBoxContainer
## 事件执行器面板。
##
## 按目录树列出事件，选一个后作为新流程启动。[br]
## 事件列表来自 [DebugSystem.event_ids]，它扫 [code]res://game/events[/code] 目录。

signal status_changed(text: String)

var _tree: Tree
var _path_label: Label
var _refresh_guard := false


func _ready() -> void:
	name = "事件"
	_build_ui()
	refresh()


func _build_ui() -> void:
	var top_row := HBoxContainer.new()
	add_child(top_row)
	var refresh_button := Button.new()
	refresh_button.text = "刷新列表"
	refresh_button.pressed.connect(refresh)
	top_row.add_child(refresh_button)
	var run_button := Button.new()
	run_button.text = "启动选中事件"
	run_button.pressed.connect(_on_run_pressed)
	top_row.add_child(run_button)

	_tree = Tree.new()
	_tree.columns = 1
	_tree.hide_root = true
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.item_selected.connect(_on_item_selected)
	add_child(_tree)

	_path_label = Label.new()
	_path_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_path_label)


## 按事件目录重建事件树，并刷新选中项的脚本路径。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var window: Variant = preload("res://scripts/debug/debug_window.tscn").instantiate()
## add_child(window)
## var panel: Variant = window.panel_at(1)
## panel.refresh()
## [/codeblock]
func refresh() -> void:
	if _tree == null:
		return
	_refresh_guard = true
	_tree.clear()
	var system := EraApp.debug_system
	if system == null:
		_refresh_guard = false
		return
	var root := _tree.create_item()
	var groups: Dictionary = {}
	for event_id in system.event_ids():
		var parts := String(event_id).split("/")
		var group_name := parts[0] if parts.size() > 1 else "(根)"
		if not groups.has(group_name):
			var group_item := _tree.create_item(root)
			group_item.set_text(0, group_name)
			group_item.set_selectable(0, false)
			groups[group_name] = group_item
		var item := _tree.create_item(groups[group_name])
		item.set_text(0, parts[parts.size() - 1])
		item.set_metadata(0, event_id)
	_refresh_guard = false
	_on_item_selected()


func _on_item_selected() -> void:
	if _refresh_guard or _tree == null:
		return
	var item := _tree.get_selected()
	var system := EraApp.debug_system
	if item == null or system == null:
		_path_label.text = ""
		return
	var event_id: Variant = item.get_metadata(0)
	if event_id == null:
		_path_label.text = ""
		return
	var script: GDScript = system.event_script(StringName(event_id))
	_path_label.text = "id：%s\n脚本：%s" % [
		event_id, "" if script == null else script.resource_path
	]


func _on_run_pressed() -> void:
	var system := EraApp.debug_system
	if system == null:
		status_changed.emit("DebugSystem 没注册")
		return
	var item := _tree.get_selected()
	if item == null:
		status_changed.emit("先选一个事件")
		return
	var event_id: Variant = item.get_metadata(0)
	if event_id == null:
		status_changed.emit("先选一个具体事件（不是目录）")
		return
	status_changed.emit("启动事件 %s" % event_id)
	var started: bool = await system.start_event(StringName(event_id))
	if not started:
		status_changed.emit("启动失败：找不到事件 %s" % event_id)


# ---------- 测试访问器 ----------

## 取事件树，供测试访问。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var window: Variant = preload("res://scripts/debug/debug_window.tscn").instantiate()
## add_child(window)
## var panel: Variant = window.panel_at(1)
## var tree: Tree = panel.events_tree()
## [/codeblock]
func events_tree() -> Tree:
	return _tree
