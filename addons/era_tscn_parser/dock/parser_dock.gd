@tool
extends PanelContainer
## Era TSCN 解析器的 Dock 面板。
## 
## 拖入一个或多个 .tscn，或点「选择文件」，把结果拼进代码区。[br]
## 接受 [code]res://[/code] 路径与项目目录内的绝对路径；项目外的文件会被忽略。[br]
## 拖拽悬停时整块亮边框，多份结果按文件注释拼接，函数名重复时自动加后缀。

const PARSER := preload("res://addons/era_tscn_parser/parser/tscn_to_era.gd")
const HIGHLIGHT_COLOR := Color(0.35, 0.72, 1.0)
const HIGHLIGHT_WIDTH := 2

@onready var _hint: Label = %Hint
@onready var _pick_button: Button = %PickButton
@onready var _mode_option: OptionButton = %ModeOption
@onready var _code_view: CodeEdit = %CodeView
@onready var _error_view: RichTextLabel = %ErrorView
@onready var _copy_button: Button = %CopyButton
@onready var _save_button: Button = %SaveButton

var _code := ""
var _file_dialog: EditorFileDialog
var _highlight_box: StyleBoxFlat
var _highlighted := false
## 上一次解析的文件列表，切换输出形式时按它重生成。
var _last_paths: PackedStringArray = []


func _ready() -> void:
	_mode_option.add_item("完整构建函数", 0)
	_mode_option.add_item("只输出链式表达式", 1)
	_pick_button.pressed.connect(_on_pick_pressed)
	_copy_button.pressed.connect(_on_copy_pressed)
	_save_button.pressed.connect(_on_save_pressed)
	_mode_option.item_selected.connect(_on_mode_selected)
	_copy_button.disabled = true
	_save_button.disabled = true
	_install_drag_forwarding(self)
	_apply_highlighter()
	_show_hint("把 .tscn 拖到这里，或点“选择文件”", Color(0.8, 0.8, 0.8))


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if _resolve_paths(data).is_empty():
		return false
	_set_highlighted(true)
	return true


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	_set_highlighted(false)
	var paths := _resolve_paths(data)
	if paths.is_empty():
		return
	parse_files(paths)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		_set_highlighted(false)


## 解析一批场景并把结果拼进代码区。
## 
## [param paths]： 场景路径列表，来自拖放或文件对话框。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## parse_files(["res://tests/scenes/panel_test.tscn"])
## [/codeblock]
## 
## [color=#98FB98][i]ⓘNotice：正常的照常出代码，失败的按文件分组写进错误区。[/i][/color]
func parse_files(paths: PackedStringArray) -> void:
	_last_paths = paths
	var blocks := PackedStringArray()
	var errors: Array[Dictionary] = []
	var used_names: Dictionary = {}
	var ok_count := 0
	for path in paths:
		var function_name := _unique_name(PARSER.function_name_for(path), used_names)
		var result: Variant = PARSER.new().parse(path, _current_mode(), function_name)
		if bool(result.ok):
			ok_count += 1
			blocks.append("## 来自 %s\n%s" % [path, str(result.code)])
			continue
		for error in result.errors:
			var entry: Dictionary = (error as Dictionary).duplicate()
			entry["file"] = path
			errors.append(entry)
	_code = "\n\n".join(blocks).strip_edges()
	_code_view.text = _code
	_copy_button.disabled = _code.is_empty()
	_save_button.disabled = _code.is_empty()
	_show_result(ok_count, errors)


## 解析一个场景并把结果显示在面板里。
## 
## [param path]： 场景路径。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## parse_scene("res://tests/scenes/panel_test.tscn")
## [/codeblock]
func parse_scene(path: String) -> void:
	parse_files(PackedStringArray([path]))


## 当前代码区的内容，校验场景用。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var text: String = generated_code()
## [/codeblock]
func generated_code() -> String:
	return _code


func _show_result(ok_count: int, errors: Array[Dictionary]) -> void:
	if errors.is_empty():
		_show_hint("解析成功：%d 份" % ok_count, Color(0.6, 0.9, 0.6))
		_error_view.text = ""
		return
	if ok_count == 0:
		_show_hint("解析失败，共 %d 处问题" % errors.size(), Color(1, 0.4, 0.4))
	else:
		_show_hint("解析完成：成功 %d 份，失败 %d 处" % [ok_count, errors.size()], Color(1, 0.85, 0.4))
	var lines := PackedStringArray()
	var current_file := ""
	for error in errors:
		var file := str(error.get("file", ""))
		if file != current_file:
			current_file = file
			if not lines.is_empty():
				lines.append("")
			lines.append(file)
		lines.append("  %s" % str(error.get("path", "")))
		lines.append("    类型：%s" % str(error.get("type", "")))
		lines.append("    原因：%s" % str(error.get("reason", "")))
	_error_view.text = "\n".join(lines)


func _install_drag_forwarding(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			(child as Control).set_drag_forwarding(Callable(), _forward_can_drop, _forward_drop)
		_install_drag_forwarding(child)


func _forward_can_drop(at_position: Vector2, data: Variant) -> bool:
	return _can_drop_data(at_position, data)


func _forward_drop(at_position: Vector2, data: Variant) -> void:
	_drop_data(at_position, data)


## 把拖放载荷里的文件路径整理成 res:// 列表。
func _resolve_paths(data: Variant) -> PackedStringArray:
	var paths := PackedStringArray()
	if not (data is Dictionary):
		return paths
	var files: Variant = (data as Dictionary).get("files", [])
	if not (files is Array or files is PackedStringArray):
		return paths
	for file in files:
		var path := _to_res_path(str(file))
		if not path.is_empty() and path.ends_with(".tscn"):
			paths.append(path)
	return paths


## 把绝对路径转成 res:// 路径，项目外的返回空串。
func _to_res_path(raw: String) -> String:
	if raw.is_empty():
		return ""
	if raw.begins_with("res://"):
		return raw
	var project_dir := ProjectSettings.globalize_path("res://").replace("\\", "/")
	var normalized := raw.replace("\\", "/")
	if not project_dir.ends_with("/"):
		project_dir += "/"
	if not normalized.begins_with(project_dir):
		return ""
	return "res://" + normalized.substr(project_dir.length())


func _unique_name(base_name: String, used_names: Dictionary) -> String:
	var candidate := base_name
	var counter := 2
	while used_names.has(candidate):
		candidate = "%s_%d" % [base_name, counter]
		counter += 1
	used_names[candidate] = true
	return candidate


func _set_highlighted(on: bool) -> void:
	if _highlighted == on:
		return
	_highlighted = on
	if on:
		add_theme_stylebox_override("panel", _make_highlight_box())
	else:
		remove_theme_stylebox_override("panel")


func _make_highlight_box() -> StyleBoxFlat:
	if _highlight_box == null:
		_highlight_box = StyleBoxFlat.new()
		_highlight_box.bg_color = Color(0, 0, 0, 0)
		_highlight_box.set_border_width_all(HIGHLIGHT_WIDTH)
		_highlight_box.border_color = HIGHLIGHT_COLOR
		_highlight_box.set_corner_radius_all(4)
	return _highlight_box


func _current_mode() -> int:
	return 1 if _mode_option.selected == 1 else 0


func _show_hint(text: String, color: Color) -> void:
	_hint.text = text
	_hint.add_theme_color_override("font_color", color)


func _apply_highlighter() -> void:
	if not Engine.is_editor_hint():
		return
	if not ClassDB.class_exists("GDScriptSyntaxHighlighter"):
		return
	var highlighter: Variant = ClassDB.instantiate("GDScriptSyntaxHighlighter")
	if highlighter != null:
		_code_view.set("syntax_highlighter", highlighter)


func _on_mode_selected(_index: int) -> void:
	if _last_paths.is_empty():
		return
	parse_files(_last_paths)


func _on_pick_pressed() -> void:
	var dialog := _ensure_dialog(EditorFileDialog.FILE_MODE_OPEN_FILES, "选择 .tscn 场景")
	dialog.popup_centered_ratio(0.4)


func _on_copy_pressed() -> void:
	if _code.is_empty():
		return
	DisplayServer.clipboard_set(_code)
	_show_hint("已复制到剪贴板（%d 字符）" % _code.length(), Color(0.6, 0.9, 0.6))


func _on_save_pressed() -> void:
	if _code.is_empty():
		return
	var dialog := _ensure_dialog(EditorFileDialog.FILE_MODE_SAVE_FILE, "存为 .gd 文件")
	dialog.popup_centered_ratio(0.4)


func _ensure_dialog(mode: int, title: String) -> EditorFileDialog:
	if _file_dialog == null:
		_file_dialog = EditorFileDialog.new()
		_file_dialog.access = EditorFileDialog.ACCESS_RESOURCES
		_file_dialog.file_mode = mode
		_file_dialog.add_filter("*.tscn", "场景")
		_file_dialog.add_filter("*.gd", "GDScript")
		_file_dialog.files_selected.connect(_on_files_selected)
		_file_dialog.file_selected.connect(_on_files_selected)
		add_child(_file_dialog)
	_file_dialog.file_mode = mode
	_file_dialog.title = title
	return _file_dialog


func _on_files_selected(paths: Variant) -> void:
	if _file_dialog != null and _file_dialog.file_mode == EditorFileDialog.FILE_MODE_SAVE_FILE:
		if paths is String:
			_save_to(paths)
		return
	# 选择场景用 FILE_MODE_OPEN_FILES，只认多选回调，避免和单选回调重复解析同一批。
	if not (paths is PackedStringArray):
		return
	parse_files(paths)


func _save_to(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_show_hint("存盘失败：%s" % error_string(FileAccess.get_open_error()), Color(1, 0.4, 0.4))
		return
	file.store_string(_code)
	file.close()
	_show_hint("已保存到 %s" % path, Color(0.6, 0.9, 0.6))
