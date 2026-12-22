extends VBoxContainer
## 口上执行器面板。
##
## 选角色、选口上方法，然后执行。
##
## 口上方法来自角色身上的 [AbstractKojoComponent]，方法名以 [code]kojo_function_[/code] 开头。[br]
## 输出画在游戏窗口的 Era 屏；本面板只当控制台。

signal status_changed(text: String)

## 口上方法的统一前缀，列方法时只认它。
const METHOD_PREFIX := "kojo_function_"

var _character_option: OptionButton
var _method_option: OptionButton
var _info_label: Label
var _result_label: Label
var _log_edit: TextEdit
var _log_lines: Array[String] = []
var _refresh_guard := false
var _character_ids: Array[StringName] = []
var _method_names: Array[StringName] = []


func _ready() -> void:
	name = "口上"
	_build_ui()
	refresh()


func _build_ui() -> void:
	var character_row := HBoxContainer.new()
	add_child(character_row)
	character_row.add_child(_make_label("角色："))
	_character_option = OptionButton.new()
	_character_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_character_option.item_selected.connect(_on_character_selected)
	character_row.add_child(_character_option)
	var character_refresh := Button.new()
	character_refresh.text = "刷新角色"
	character_refresh.pressed.connect(refresh)
	character_row.add_child(character_refresh)

	var method_row := HBoxContainer.new()
	add_child(method_row)
	method_row.add_child(_make_label("口上："))
	_method_option = OptionButton.new()
	_method_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_method_option.item_selected.connect(_on_method_selected)
	method_row.add_child(_method_option)
	var method_refresh := Button.new()
	method_refresh.text = "刷新口上"
	method_refresh.pressed.connect(_refresh_methods)
	method_row.add_child(method_refresh)

	_info_label = Label.new()
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_label.custom_minimum_size = Vector2(0, 64)
	add_child(_info_label)

	var run_row := HBoxContainer.new()
	add_child(run_row)
	var run_button := Button.new()
	run_button.text = "执行口上"
	run_button.pressed.connect(_on_run_pressed)
	run_row.add_child(run_button)
	_result_label = Label.new()
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	run_row.add_child(_result_label)

	add_child(_make_label("执行日志（最近 20 条）："))
	_log_edit = TextEdit.new()
	_log_edit.editable = false
	_log_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_edit.custom_minimum_size = Vector2(0, 160)
	add_child(_log_edit)


func _make_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	return label


## 重新读角色表，只列装了口上组件的角色。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var panel: Variant = preload("res://scripts/debug/panels/debug_panel_kojo.gd").new()
## add_child(panel)
## panel.refresh()
## [/codeblock]
func refresh() -> void:
	var game := EraApp.game_model
	if game == null or game.character_book == null:
		status_changed.emit("GameModel 或角色表没准备好")
		return
	_refresh_guard = true
	_character_option.clear()
	_character_ids.clear()
	for character in game.character_book.characters:
		if character == null:
			continue
		if character.get_component(AbstractKojoComponent) == null:
			continue
		_character_ids.append(character.registry_str)
		_character_option.add_item(String(character.registry_str))
	_refresh_guard = false
	if _character_option.item_count > 0:
		_character_option.selected = 0
		_refresh_methods()
	else:
		_method_option.clear()
		_method_names.clear()
		_info_label.text = "没有装了口上组件的角色"


func _selected_character_id() -> StringName:
	if _character_option == null or _character_option.selected < 0:
		return &""
	if _character_option.selected >= _character_ids.size():
		return &""
	return _character_ids[_character_option.selected]


func _selected_method() -> StringName:
	if _method_option == null or _method_option.selected < 0:
		return &""
	if _method_option.selected >= _method_names.size():
		return &""
	return _method_names[_method_option.selected]


func _on_character_selected(_index: int) -> void:
	if _refresh_guard:
		return
	_refresh_methods()


## 重读当前角色的口上方法列表。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## panel.refresh()
## panel._refresh_methods()
## [/codeblock]
func _refresh_methods() -> void:
	_method_option.clear()
	_method_names.clear()
	var component := _selected_kojo_component()
	if component == null:
		_info_label.text = "先选角色"
		return
	var found: Dictionary = {}
	for method in component.get_method_list():
		var method_name := StringName(String(method.get("name", "")))
		if not String(method_name).begins_with(METHOD_PREFIX):
			continue
		found[method_name] = true
	for method_name in found:
		_method_names.append(method_name)
	_method_names.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
	for method_name in _method_names:
		_method_option.add_item(String(method_name))
	if _method_option.item_count > 0:
		_method_option.selected = 0
	_refresh_info()


func _on_method_selected(_index: int) -> void:
	_refresh_info()


func _refresh_info() -> void:
	var character_id := _selected_character_id()
	var method_name := _selected_method()
	if character_id == &"" or method_name == &"":
		_info_label.text = "先选角色和口上"
		return
	var component := _selected_kojo_component()
	var script: Script = component.get_script() if component != null else null
	_info_label.text = "角色：%s\n口上组件：%s\n方法：%s" % [
		String(character_id),
		script.get_global_name() if script != null else "",
		String(method_name),
	]


func _selected_kojo_component() -> AbstractKojoComponent:
	var character_id := _selected_character_id()
	if character_id == &"":
		return null
	var game := EraApp.game_model
	if game == null:
		return null
	var character := game.find_character(character_id)
	if character == null:
		return null
	return character.get_component(AbstractKojoComponent) as AbstractKojoComponent


func _on_run_pressed() -> void:
	var system := EraApp.debug_system
	if system == null:
		_result_label.text = "DebugSystem 没注册"
		return
	var character_id := _selected_character_id()
	var method_name := _selected_method()
	if character_id == &"" or method_name == &"":
		_result_label.text = "先选角色和口上"
		return
	var component := _selected_kojo_component()
	if component == null:
		_result_label.text = "这个角色没有口上组件"
		return
	_result_label.text = "执行中…"
	status_changed.emit("执行口上 %s / %s" % [character_id, method_name])
	_append_log("开始 %s / %s" % [character_id, method_name])
	await system.abort_and_clear()
	var result: Variant = await component.call(method_name)
	_result_label.text = "返回值：%s" % str(result)
	_append_log("结束 %s / %s → %s" % [character_id, method_name, str(result)])
	status_changed.emit("口上执行结束：%s / %s" % [character_id, method_name])


func _append_log(line: String) -> void:
	_log_lines.append(line)
	if _log_lines.size() > 20:
		_log_lines.remove_at(0)
	if _log_edit != null:
		_log_edit.text = "\n".join(_log_lines)


# ---------- 测试访问器 ----------

## 取角色下拉框，供测试访问。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var window: Variant = preload("res://scripts/debug/debug_window.tscn").instantiate()
## add_child(window)
## var panel: Variant = window.panel_at(0)
## var characters: OptionButton = panel.characters_option()
## print(characters.item_count)
## [/codeblock]
func characters_option() -> OptionButton:
	return _character_option


## 取口上下拉框，供测试访问。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var window: Variant = preload("res://scripts/debug/debug_window.tscn").instantiate()
## add_child(window)
## var panel: Variant = window.panel_at(0)
## var methods: OptionButton = panel.methods_option()
## print(methods.item_count)
## [/codeblock]
func methods_option() -> OptionButton:
	return _method_option


## 取「执行口上」按钮，供测试访问。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var window: Variant = preload("res://scripts/debug/debug_window.tscn").instantiate()
## add_child(window)
## var panel: Variant = window.panel_at(0)
## var run: Button = panel.run_button()
## print(run.text)
## [/codeblock]
func run_button() -> Button:
	return _find_button("执行口上")


func _find_button(text: String) -> Button:
	for child in find_children("*", "Button", true, false):
		if (child as Button).text == text:
			return child
	return null
