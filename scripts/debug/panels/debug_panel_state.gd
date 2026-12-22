extends VBoxContainer
## 数值面板。
##
## 显示天数、FLAG、TARGET、主角、组件字段和组件方法。[br]
## 读取走 DebugSystem.state_snapshot()。写入直接调 [GameModel] 与角色组件的方法。

signal status_changed(text: String)

## 生命周期方法和引擎回调不暴露给调试面板。
const HIDDEN_METHODS := [&"_init", &"_ready", &"_notification", &"_to_string"]

var _day_edit: LineEdit
var _target_option: OptionButton
var _protagonist_option: OptionButton

var _flags_tree: Tree
var _flag_key_edit: LineEdit
var _flag_value_edit: LineEdit

var _character_option: OptionButton
var _component_option: OptionButton
var _fields_tree: Tree
var _field_edit: LineEdit
var _value_edit: LineEdit

var _method_option: OptionButton
var _method_args_edit: LineEdit

var _state: Dictionary = {}
var _characters: Array = []
var _components: Array = []
var _flag_keys: Array[StringName] = []
var _field_names: Array[StringName] = []
var _method_names: Array[StringName] = []
var _refresh_guard := false


func _ready() -> void:
	name = "数值"
	_build_ui()
	refresh()


func _build_ui() -> void:
	var top_row := HBoxContainer.new()
	add_child(top_row)
	var refresh_button := Button.new()
	refresh_button.text = "刷新数值"
	refresh_button.pressed.connect(refresh)
	top_row.add_child(refresh_button)
	top_row.add_child(_label("天数："))
	_day_edit = LineEdit.new()
	_day_edit.custom_minimum_size = Vector2(64, 0)
	top_row.add_child(_day_edit)
	var day_button := Button.new()
	day_button.text = "设置天数"
	day_button.pressed.connect(_on_set_day)
	top_row.add_child(day_button)

	var target_row := HBoxContainer.new()
	add_child(target_row)
	target_row.add_child(_label("TARGET："))
	_target_option = OptionButton.new()
	_target_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_target_option.item_selected.connect(_on_target_selected)
	target_row.add_child(_target_option)
	target_row.add_child(_label("主角："))
	_protagonist_option = OptionButton.new()
	_protagonist_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_protagonist_option.item_selected.connect(_on_protagonist_selected)
	target_row.add_child(_protagonist_option)

	add_child(_label("全局 FLAG："))
	_flags_tree = Tree.new()
	_flags_tree.columns = 2
	_flags_tree.hide_root = true
	_flags_tree.custom_minimum_size = Vector2(0, 110)
	_flags_tree.item_selected.connect(_on_flag_selected)
	add_child(_flags_tree)
	var flag_row := HBoxContainer.new()
	add_child(flag_row)
	_flag_key_edit = LineEdit.new()
	_flag_key_edit.placeholder_text = "键"
	_flag_key_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flag_row.add_child(_flag_key_edit)
	_flag_value_edit = LineEdit.new()
	_flag_value_edit.placeholder_text = "整数值"
	_flag_value_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flag_row.add_child(_flag_value_edit)
	var flag_set := Button.new()
	flag_set.text = "设置"
	flag_set.pressed.connect(_on_set_flag)
	flag_row.add_child(flag_set)
	var flag_remove := Button.new()
	flag_remove.text = "删除"
	flag_remove.pressed.connect(_on_remove_flag)
	flag_row.add_child(flag_remove)

	add_child(_label("角色组件："))
	var character_row := HBoxContainer.new()
	add_child(character_row)
	_character_option = OptionButton.new()
	_character_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_character_option.item_selected.connect(_on_character_selected)
	character_row.add_child(_character_option)
	_component_option = OptionButton.new()
	_component_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_component_option.item_selected.connect(_on_component_selected)
	character_row.add_child(_component_option)

	_fields_tree = Tree.new()
	_fields_tree.columns = 2
	_fields_tree.hide_root = true
	_fields_tree.custom_minimum_size = Vector2(0, 140)
	_fields_tree.item_selected.connect(_on_field_selected)
	add_child(_fields_tree)
	var field_row := HBoxContainer.new()
	add_child(field_row)
	_field_edit = LineEdit.new()
	_field_edit.placeholder_text = "字段名"
	_field_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field_row.add_child(_field_edit)
	_value_edit = LineEdit.new()
	_value_edit.placeholder_text = "新值（整数/浮点/布尔/文本）"
	_value_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field_row.add_child(_value_edit)
	var write_button := Button.new()
	write_button.text = "写入字段"
	write_button.pressed.connect(_on_write_field)
	field_row.add_child(write_button)

	add_child(_label("组件方法："))
	var method_row := HBoxContainer.new()
	add_child(method_row)
	_method_option = OptionButton.new()
	_method_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	method_row.add_child(_method_option)
	_method_args_edit = LineEdit.new()
	_method_args_edit.placeholder_text = "参数用逗号分隔（支持整数/浮点/true/false/\"文本\"）"
	_method_args_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	method_row.add_child(_method_args_edit)
	var call_button := Button.new()
	call_button.text = "调用方法"
	call_button.pressed.connect(_on_call_method)
	method_row.add_child(call_button)


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	return label


## 从 [method DebugSystem.state_snapshot] 重新读一遍数值，刷新天数、FLAG、角色与组件。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var window: Variant = preload("res://scripts/debug/debug_window.tscn").instantiate()
## add_child(window)
## var panel: Variant = window.panel_at(2)
## panel.refresh()
## [/codeblock]
func refresh() -> void:
	var system := EraApp.debug_system
	if system == null:
		return
	_state = system.state_snapshot()
	if _state.is_empty():
		return
	_refresh_guard = true
	_characters = _state.get("characters", [])
	_day_edit.text = str(_state.get("day", 1))
	_fill_character_options()
	_fill_flags()
	_refresh_guard = false
	_on_character_selected(0)


func _fill_character_options() -> void:
	var target_id: StringName = StringName(_state.get("target_id", &""))
	var protagonist_id: StringName = StringName(_state.get("protagonist_id", &""))
	_target_option.clear()
	_target_option.add_item("（无）")
	_target_option.set_item_metadata(0, &"")
	for index in _characters.size():
		var character: Dictionary = _characters[index]
		_target_option.add_item(String(character.get("id", "")))
		_target_option.set_item_metadata(index + 1, StringName(character.get("id", &"")))
		if StringName(character.get("id", &"")) == target_id:
			_target_option.select(index + 1)
	_protagonist_option.clear()
	for index in _characters.size():
		var character: Dictionary = _characters[index]
		_protagonist_option.add_item(String(character.get("id", "")))
		_protagonist_option.set_item_metadata(index, StringName(character.get("id", &"")))
		if StringName(character.get("id", &"")) == protagonist_id:
			_protagonist_option.select(index)
	_character_option.clear()
	for index in _characters.size():
		_character_option.add_item(String(_characters[index].get("id", "")))
	if _character_option.item_count > 0:
		_character_option.select(0)


func _fill_flags() -> void:
	if _flags_tree == null:
		return
	_flags_tree.clear()
	_flag_keys.clear()
	var flags: Dictionary = _state.get("flags", {})
	var root := _flags_tree.create_item()
	for key in flags:
		var item := _flags_tree.create_item(root)
		item.set_text(0, String(key))
		item.set_text(1, str(flags[key]))
		item.set_metadata(0, StringName(key))
		_flag_keys.append(StringName(key))


func _on_set_day() -> void:
	var value := int(_day_edit.text.strip_edges())
	EraApp.game_model.set_day(value)
	status_changed.emit("天数已设为 %d" % value)
	refresh()


func _on_target_selected(index: int) -> void:
	if _refresh_guard:
		return
	var id: Variant = _target_option.get_item_metadata(index)
	var character: Character = null
	if StringName(id) != &"":
		character = EraApp.game_model.find_character(StringName(id))
	EraApp.game_model.set_target(character)
	status_changed.emit("TARGET → %s" % str(id))


func _on_protagonist_selected(index: int) -> void:
	if _refresh_guard:
		return
	var id := StringName(_protagonist_option.get_item_metadata(index))
	EraApp.game_model.set_protagonist(id)
	status_changed.emit("主角 → %s" % id)


func _on_flag_selected() -> void:
	var item := _flags_tree.get_selected()
	if item == null:
		return
	_flag_key_edit.text = item.get_text(0)
	_flag_value_edit.text = item.get_text(1)


func _on_set_flag() -> void:
	var key := StringName(_flag_key_edit.text.strip_edges())
	if key == &"":
		status_changed.emit("FLAG 键不能为空")
		return
	var value := int(_flag_value_edit.text.strip_edges())
	EraApp.game_model.set_flag(key, value)
	status_changed.emit("FLAG %s = %d" % [key, value])
	refresh()


func _on_remove_flag() -> void:
	var key := StringName(_flag_key_edit.text.strip_edges())
	if key == &"":
		return
	EraApp.game_model.remove_flag(key)
	status_changed.emit("FLAG %s 已删除" % key)
	refresh()


func _on_character_selected(_index: int) -> void:
	if _refresh_guard or _character_option.item_count == 0:
		return
	var character_index := _character_option.selected
	if character_index < 0 or character_index >= _characters.size():
		return
	_components = _characters[character_index].get("components", [])
	_component_option.clear()
	for component in _components:
		_component_option.add_item("%s（%s）" % [component.get("display_name", ""), component.get("class", "")])
	if _component_option.item_count > 0:
		_component_option.select(0)
		_on_component_selected(0)
	else:
		_fields_tree.clear()
		_method_option.clear()


func _on_component_selected(_index: int) -> void:
	var component_index := _component_option.selected
	if component_index < 0 or component_index >= _components.size():
		return
	var component: Dictionary = _components[component_index]
	_fill_fields(component.get("fields", {}))
	_fill_methods(component.get("class", ""))


func _fill_fields(fields: Dictionary) -> void:
	_fields_tree.clear()
	_field_names.clear()
	var root := _fields_tree.create_item()
	for field_name in fields:
		var item := _fields_tree.create_item(root)
		item.set_text(0, String(field_name))
		item.set_text(1, str(fields[field_name]))
		item.set_metadata(0, StringName(field_name))
		_field_names.append(StringName(field_name))


func _fill_methods(component_class: String) -> void:
	_method_option.clear()
	_method_names.clear()
	var component := _find_component(component_class)
	if component == null:
		return
	var script: Script = component.get_script()
	if script == null:
		return
	for method in script.get_script_method_list():
		var method_name := StringName(method.get("name", ""))
		if String(method_name).begins_with("_") or HIDDEN_METHODS.has(method_name):
			continue
		if _method_names.has(method_name):
			continue
		_method_names.append(method_name)
		_method_option.add_item(String(method_name))


func _on_field_selected() -> void:
	var item := _fields_tree.get_selected()
	if item == null:
		return
	_field_edit.text = item.get_text(0)
	_value_edit.text = item.get_text(1)


func _on_write_field() -> void:
	var character_id := _selected_character_id()
	var component_class := _selected_component_class()
	if character_id == &"" or component_class == "":
		status_changed.emit("先选角色和组件")
		return
	var field_name := StringName(_field_edit.text.strip_edges())
	if field_name == &"":
		status_changed.emit("字段名不能为空")
		return
	var value: Variant = _parse_scalar(_value_edit.text)
	var component := _find_component(component_class)
	if component == null:
		status_changed.emit("写入失败：角色「%s」没有组件「%s」" % [character_id, component_class])
		return
	var result: Dictionary = component.set_field_value(field_name, value)
	if bool(result.get("ok", false)):
		status_changed.emit("写入 %s.%s = %s 成功" % [component_class, field_name, str(value)])
		refresh()
	else:
		status_changed.emit("写入失败：%s" % result.get("reason", ""))


func _on_call_method() -> void:
	var character_id := _selected_character_id()
	var component_class := _selected_component_class()
	if character_id == &"" or component_class == "":
		status_changed.emit("先选角色和组件")
		return
	if _method_option.selected < 0 or _method_option.selected >= _method_names.size():
		status_changed.emit("先选方法")
		return
	var method_name := _method_names[_method_option.selected]
	var args: Array = []
	var raw := _method_args_edit.text.strip_edges()
	if raw != "":
		for token in raw.split(","):
			args.append(_parse_scalar(token))
	var component := _find_component(component_class)
	if component == null:
		status_changed.emit("调用失败：角色「%s」没有组件「%s」" % [character_id, component_class])
		return
	if HIDDEN_METHODS.has(method_name):
		status_changed.emit("调用失败：方法「%s」不对外" % method_name)
		return
	var info := _method_info(component, method_name)
	if info.is_empty():
		status_changed.emit("调用失败：组件「%s」没有方法「%s」" % [component_class, method_name])
		return
	var required := int(info.get("required", 0))
	var total := int(info.get("total", 0))
	if args.size() < required or args.size() > total:
		status_changed.emit("调用失败：方法「%s」需要 %d~%d 个参数，给了 %d 个" % [
			method_name, required, total, args.size()
		])
		return
	var result: Variant = component.callv(method_name, args)
	status_changed.emit("调用 %s 成功，返回：%s" % [method_name, str(result)])
	refresh()


## 取方法的必填参数个数与总参数个数，找不到方法时返回空字典。
func _method_info(component: Object, target_method: StringName) -> Dictionary:
	for method in component.get_method_list():
		if StringName(method.get("name", "")) != target_method:
			continue
		var method_args: Array = method.get("args", [])
		var defaults: Array = method.get("default_args", [])
		return {
			"total": method_args.size(),
			"required": method_args.size() - defaults.size(),
		}
	return {}


func _selected_character_id() -> StringName:
	if _character_option.item_count == 0 or _character_option.selected < 0:
		return &""
	var index := _character_option.selected
	if index >= _characters.size():
		return &""
	return StringName(_characters[index].get("id", &""))


func _selected_component_class() -> String:
	var index := _component_option.selected
	if index < 0 or index >= _components.size():
		return ""
	return String(_components[index].get("class", ""))


func _find_component(component_class: String) -> EraCharacterComponent:
	var character_id := _selected_character_id()
	if character_id == &"":
		return null
	var character := EraApp.game_model.find_character(character_id)
	if character == null:
		return null
	for component in character.components:
		if component == null:
			continue
		var script: Script = component.get_script()
		if script != null and script.get_global_name() == component_class:
			return component
	return null


## 把文本转成标量。能识别整数、浮点、true、false 和带引号文本，其它按 String 处理。
func _parse_scalar(text: String) -> Variant:
	var trimmed := text.strip_edges()
	if trimmed.is_valid_int():
		return int(trimmed)
	if trimmed.is_valid_float():
		return float(trimmed)
	if trimmed == "true":
		return true
	if trimmed == "false":
		return false
	if trimmed.begins_with("&"):
		return StringName(trimmed.trim_prefix("&").strip_edges().trim_prefix("\"").trim_suffix("\""))
	if trimmed.begins_with("\"") and trimmed.ends_with("\"") and trimmed.length() >= 2:
		return trimmed.substr(1, trimmed.length() - 2)
	return trimmed


# ---------- 测试访问器 ----------

## 取全局 FLAG 树，供测试访问。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var window: Variant = preload("res://scripts/debug/debug_window.tscn").instantiate()
## add_child(window)
## var panel: Variant = window.panel_at(2)
## var tree: Tree = panel.flags_tree()
## [/codeblock]
func flags_tree() -> Tree:
	return _flags_tree


## 取组件字段树，供测试访问。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var window: Variant = preload("res://scripts/debug/debug_window.tscn").instantiate()
## add_child(window)
## var panel: Variant = window.panel_at(2)
## var tree: Tree = panel.fields_tree()
## [/codeblock]
func fields_tree() -> Tree:
	return _fields_tree


## 取角色下拉框，供测试访问。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var window: Variant = preload("res://scripts/debug/debug_window.tscn").instantiate()
## add_child(window)
## var panel: Variant = window.panel_at(2)
## var characters: OptionButton = panel.characters_option()
## print(characters.item_count)
## [/codeblock]
func characters_option() -> OptionButton:
	return _character_option
