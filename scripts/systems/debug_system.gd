class_name DebugSystem
extends AbstractSystem
## DEBUG 工具的系统层。
##
## 只在调试构建注册。
##
## 职责：事件查询、游戏状态快照、UI 节点树、中止当前流程、窗口生命周期。[br]
## [b]不写 Model[/b]。改值由调试面板直接调 Model 与角色组件的方法。
##
## 入口：游戏窗口里按 F12 切换调试窗口。窗口是 [code]Window[/code]，独立原生窗口。[br]
## 只在调试构建 + 桌面平台可用；headless / release / Android 上 [method can_open_window] 返回 false，[br]
## 但系统本身仍然存在，headless 测试要用。
##
## 中止语义见 [method abort_and_clear]：旧流程冻结、清屏、之后由调试内容接管。

## QF System 注册名。
const NAME: String = "DebugSystem"

## 调试窗口场景。
const WINDOW_SCENE := preload("res://scripts/debug/debug_window.tscn")

## 窗口位置/大小/置顶的记忆文件。
const CONFIG_PATH := "user://debug_window.cfg"

## 默认 / 最小窗口尺寸。
const DEFAULT_SIZE := Vector2i(960, 640)
const MIN_SIZE := Vector2i(720, 480)

## 调试窗口。懒创建，F12 之前为 null。
var _window: Window


## 取 QF 注册名，固定返回 [constant NAME]。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var system := EraApp.debug_system
## var name := system.get_system_name()
## [/codeblock]
func get_system_name() -> String:
	return NAME


## 初始化系统，登记 F12 输入处理。
##
## 由框架在注册后自动调用，业务代码不要自己调。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## # 由 QF 架构在注册后自动调用，业务代码不需要手动调。
## [/codeblock]
func init() -> void:
	set_process_unhandled_input(true)


# ---------- 窗口 ----------

## 判断这个环境能不能开原生调试窗口。
##
## 条件是调试构建、桌面平台且不是 headless。headless 测试里系统仍然存在，可以直接调查询方法。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## if EraApp.debug_system.can_open_window():
##     EraApp.debug_system.open_window()
## [/codeblock]
func can_open_window() -> bool:
	return OS.is_debug_build() and OS.has_feature("pc") and DisplayServer.get_name() != "headless"


## 判断调试窗口是否正在显示。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var opened := EraApp.debug_system.is_window_open()
## [/codeblock]
func is_window_open() -> bool:
	return _window != null and _window.visible


## 切换调试窗口显示，第一次调用时创建窗口。
##
## 打开时套用上次保存的位置和大小，隐藏时把当前位置写回配置文件。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## EraApp.debug_system.toggle_window()
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 环境不支持时直接返回，不报错也不建窗口，先查 [method can_open_window]。[/i][/color]
func toggle_window() -> void:
	if not can_open_window():
		return
	if _window == null:
		_create_window()
	if _window == null:
		return
	_window.visible = not _window.visible
	if _window.visible:
		_apply_saved_bounds()
		_window.grab_focus()
	else:
		_save_bounds()


## 打开调试窗口，已经开着就什么都不做。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## EraApp.debug_system.open_window()
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 环境不支持时静默返回，先查 [method can_open_window]。[/i][/color]
func open_window() -> void:
	if _window != null and _window.visible:
		return
	toggle_window()


## 隐藏调试窗口，窗口实例与已有状态都保留。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## EraApp.debug_system.hide_window()
## [/codeblock]
func hide_window() -> void:
	if _window == null or not _window.visible:
		return
	_window.hide()
	_save_bounds()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode != KEY_F12:
		return
	if not can_open_window():
		return
	toggle_window()
	get_viewport().set_input_as_handled()


func _create_window() -> void:
	_window = WINDOW_SCENE.instantiate() as Window
	if _window == null:
		push_warning("DebugSystem：调试窗口场景不是 Window")
		return
	_window.title = "Era DEBUG"
	_window.min_size = MIN_SIZE
	_window.size = DEFAULT_SIZE
	_window.close_requested.connect(_on_window_close_requested)
	# 根窗口默认可能开启「子窗口内嵌」，那样调试窗口会画在游戏窗口里；
	# 这里关掉，让调试窗口成为真正的系统窗口（只影响本次进程的调试窗口）。
	var root_window := get_tree().root
	if root_window != null:
		root_window.gui_embed_subwindows = false
	get_tree().root.add_child(_window)
	_window.hide()
	_apply_saved_bounds()


## 点窗口右上角 X：只隐藏，不销毁。日志和选择状态保留，F12 可以再开。
func _on_window_close_requested() -> void:
	if _window == null:
		return
	_window.hide()
	_save_bounds()


func _apply_saved_bounds() -> void:
	if _window == null:
		return
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) == OK:
		var size := Vector2i(
			int(config.get_value("window", "size_x", DEFAULT_SIZE.x)),
			int(config.get_value("window", "size_y", DEFAULT_SIZE.y))
		)
		_window.size = size.max(MIN_SIZE)
		var position := Vector2i(
			int(config.get_value("window", "position_x", 0)),
			int(config.get_value("window", "position_y", 0))
		)
		_window.position = _clamp_to_screen(position, _window.size)
		_window.always_on_top = bool(config.get_value("window", "always_on_top", false))
	else:
		_window.size = DEFAULT_SIZE
		var screen := DisplayServer.window_get_current_screen()
		var usable := DisplayServer.screen_get_usable_rect(screen)
		_window.position = usable.position + (usable.size - _window.size) / 2


func _save_bounds() -> void:
	if _window == null:
		return
	var config := ConfigFile.new()
	config.set_value("window", "position_x", _window.position.x)
	config.set_value("window", "position_y", _window.position.y)
	config.set_value("window", "size_x", _window.size.x)
	config.set_value("window", "size_y", _window.size.y)
	config.set_value("window", "always_on_top", _window.always_on_top)
	config.save(CONFIG_PATH)


## 把窗口位置夹到当前屏幕可用区域内，避免多显示器拔插后跑到屏幕外。
func _clamp_to_screen(position: Vector2i, size: Vector2i) -> Vector2i:
	var screen := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen)
	var clamped := position
	clamped.x = clampi(clamped.x, usable.position.x, usable.position.x + maxi(0, usable.size.x - size.x))
	clamped.y = clampi(clamped.y, usable.position.y, usable.position.y + maxi(0, usable.size.y - size.y))
	return clamped


# ---------- 中止 ----------

## 中止当前事件流程并清屏，让调试内容接管屏幕。
##
## 步骤依次是：中止旧流程，等两帧让旧协程把余下的同步代码跑完并冻结，清屏，清除中止标记。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## await EraApp.debug_system.abort_and_clear()
## Era.show(Era.text("调试内容从这里开始"))
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 这是协程，调用点必须写 await，否则后面的代码会先于清屏执行。[/i][/color]
func abort_and_clear() -> void:
	Era.abort_flow()
	await get_tree().process_frame
	await get_tree().process_frame
	Era.clear()
	Era.reset_abort()


## 从调试面板启动一个事件，先中止旧流程再作为新流程启动。
##
## [param event_id]： 事件 id，例如 [code]system/title[/code]。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var started: bool = await EraApp.debug_system.start_event(&"system/title")
## [/codeblock]
##
## [color=red][i]✗Error: 返回 [code]false[/code] 表示找不到这个事件脚本，流程没有启动。[/i][/color]
func start_event(event_id: StringName) -> bool:
	var script: GDScript = event_script(event_id)
	if script == null:
		return false
	await abort_and_clear()
	await Era.start(script)
	return true


# ---------- 事件 ----------

## 事件脚本所在目录，调试面板列事件时扫这里。
const EVENT_DIR := "res://game/events"

## 列出事件目录下全部事件 id，id 是去掉目录前缀和后缀的相对路径。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var ids := EraApp.debug_system.event_ids()
## [/codeblock]
func event_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for path in _scan_event_files(EVENT_DIR):
		var relative := path.trim_prefix(EVENT_DIR + "/").trim_suffix(".gd")
		result.append(StringName(relative))
	result.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
	return result


## 按事件 id 取事件脚本。
##
## [param event_id]： 事件 id，例如 [code]system/title[/code]。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var script: GDScript = EraApp.debug_system.event_script(&"system/title")
## [/codeblock]
##
## [color=red][i]✗Error: 事件脚本不存在时返回 [code]null[/code]。[/i][/color]
func event_script(event_id: StringName) -> GDScript:
	if event_id == &"":
		return null
	var path := "%s/%s.gd" % [EVENT_DIR, String(event_id)]
	if not ResourceLoader.exists(path):
		return null
	return load(path) as GDScript


## 递归列出事件目录下的脚本路径，路径为 res:// 形式。目录打不开时警告并返回空。
func _scan_event_files(dir_path: String) -> Array[String]:
	var result: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		push_warning("DebugSystem：打不开事件目录「%s」" % dir_path)
		return result
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if entry.begins_with("."):
			entry = dir.get_next()
			continue
		var full_path := dir_path.path_join(entry)
		if dir.current_is_dir():
			result.append_array(_scan_event_files(full_path))
		elif full_path.ends_with(".gd"):
			result.append(full_path)
		entry = dir.get_next()
	dir.list_dir_end()
	return result


# ---------- 数值 ----------

## 只读取数，取一份当前游戏状态的快照。
##
## 返回的字典带 day、flags、target_id、protagonist_id 和 characters。[br]
## characters 每项带 id、display_name、callname 与 components，components 每项带 class、display_name 与 fields。[br]
## 只读 Model 与组件，不写任何东西。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var snapshot := EraApp.debug_system.state_snapshot()
## print(snapshot.get("day", 1))
## [/codeblock]
##
## [color=red][i]✗Error: GameModel 没注册时返回空字典。[/i][/color]
func state_snapshot() -> Dictionary:
	var game := get_model(GameModel.NAME) as GameModel
	if game == null:
		return {}
	var characters: Array = []
	if game.character_book != null:
		for character in game.character_book.characters:
			if character == null:
				continue
			var components: Array = []
			for component in character.components:
				if component == null:
					continue
				var script: Script = component.get_script()
				components.append({
					"class": script.get_global_name() if script != null else "",
					"display_name": component.get_display_name(),
					"fields": component.to_fields(),
				})
			characters.append({
				"id": character.registry_str,
				"display_name": character.display_name,
				"callname": character.call_name,
				"components": components,
			})
	return {
		"day": game.day,
		"flags": game.flags.duplicate(),
		"target_id": game.current_target.registry_str if game.current_target != null else &"",
		"protagonist_id": game.protagonist_id,
		"characters": characters,
	}


# ---------- UI 节点树 ----------

## 取游戏窗口的节点树，排除调试窗口自身。
##
## 每项带 path、name、class、depth 和 control，其中 [code]control[/code] 只在 Control 节点上有值。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## for node_info in EraApp.debug_system.ui_nodes():
##     print(node_info.get("path", ""))
## [/codeblock]
func ui_nodes() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var root := get_tree().root
	if root == null:
		return result
	for child in root.get_children():
		_collect_ui(child, "", 0, result)
	return result


func _collect_ui(node: Node, parent_path: String, depth: int, out: Array[Dictionary]) -> void:
	if _window != null and is_instance_valid(_window) and (node == _window or _window.is_ancestor_of(node)):
		return
	var path := String(node.name) if parent_path == "" else parent_path + "/" + String(node.name)
	out.append({
		"path": path,
		"name": String(node.name),
		"class": node.get_class(),
		"depth": depth,
		"control": node if node is Control else null,
	})
	for child in node.get_children():
		_collect_ui(child, path, depth + 1, out)
