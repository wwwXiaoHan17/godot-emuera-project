class_name SaveUtility
extends AbstractUtility
## JSON 存档读写工具。
##
## 属于 QFramework Utility 层，带版本检查。[br]
## 读写逻辑从旧静态门面逐字搬来，输入改为 [GameModel]：[br]
## [method save_model] 内部经 [method GameModel.to_snapshot] 取数；[br]
## [method load_into_model] 解析成功后经 [method GameModel.apply_snapshot] 回灌模型。[br]
## 返回值同时带回快照实例，两用。顶层键 save_version / min_supported / day /[br]
## flags / protagonist_id / book 不变。[br]
## 旧档里的 kojo_visible 键已不再读写，列在 [constant KNOWN_KEYS] 里只为读档时不刷未知键警告。
##
## 读档带版本检查，过旧会拒载并返回错误文案。读取采用宽容策略：缺失补默认，[br]
## 未知键汇总后 push_warning。组件可以实现可选钩子 [code]on_load_fixup(old_version)[/code][br]
## 来完成存档迁移，未实现则不调用。
##
## 旧静态门面已删除：读写走本类的 [method save_model] 与 [method load_into_model]。

## 当前存档版本。
const SAVE_VERSION := 2
## 引擎最低支持载入的存档版本。save_version 低于它时拒载。
const MIN_SUPPORTED := 1
## 存档顶层已知键；之外的键汇总进宽容警告。[br]
## kojo_visible 是旧档遗留键，不再读写，留在这里只为旧档读入时不刷未知键警告。
const KNOWN_KEYS := ["save_version", "min_supported", "day", "flags", "protagonist_id", "book", "kojo_visible"]


## QF Utility 注册名。
const NAME: String = "SaveUtility"


## 取 QF 注册名，固定返回 [constant NAME]。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var utility := EraApp.get_utility(SaveUtility.NAME) as SaveUtility
## var name := utility.get_utility_name()
## [/codeblock]
func get_utility_name() -> String:
	return NAME


## 初始化工具。
##
## 由框架在注册后自动调用，这里没有要准备的东西。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## # 由 QF 架构在注册后自动调用，业务代码不需要手动调。
## [/codeblock]
func init() -> void:
	pass


## 取指定槽位的存档文件路径。
##
## [param slot]： 存档槽位编号，决定文件名，槽位 1 对应 [code]user://save_slot1.json[/code]。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var path := SaveUtility.slot_path(1)
## print(path)
## [/codeblock]
static func slot_path(slot: int) -> String:
	return "user://save_slot%d.json" % slot


## 写存档，模型版。
##
## [param slot]： 存档槽位编号。
##
## [param model]： 要存档的游戏模型，传 [code]null[/code] 会写一份默认值存档。
##
## 先经 [method GameModel.to_snapshot] 取快照，再转调 [method save_snapshot] 落盘。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var utility := EraApp.get_utility(SaveUtility.NAME) as SaveUtility
## var result: Dictionary = utility.save_model(1, EraApp.game_model)
## if bool(result.get("ok", false)):
##     print("写好了 ", result.get("path", ""))
## [/codeblock]
##
## [color=red][i]✗Error: 返回 [code]{ok: false, path, error}[/code]，error 是中文原因，通常是存档文件打不开。[/i][/color]
func save_model(slot: int, model: GameModel) -> Dictionary:
	return save_snapshot(slot, null if model == null else model.to_snapshot())


## 写存档，快照版。
##
## [param slot]： 存档槽位编号。
##
## [param snapshot]： 要落盘的快照，传 [code]null[/code] 会写一份默认值存档，主要是测试用。
##
## 命令层与测试共用的落盘体，只写文件，不碰 Model。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var utility := EraApp.get_utility(SaveUtility.NAME) as SaveUtility
## var result: Dictionary = utility.save_snapshot(1, EraApp.game_model.to_snapshot())
## [/codeblock]
##
## [color=red][i]✗Error: 返回 [code]{ok: false, path, error}[/code]，error 是中文原因，通常是存档文件打不开。[/i][/color]
func save_snapshot(slot: int, snapshot: GameSnapshot) -> Dictionary:
	var path := slot_path(slot)
	var book_dict := {"characters": []}
	var protagonist_id := &"player"
	var payload := {
		"save_version": SAVE_VERSION,
		"min_supported": MIN_SUPPORTED,
		"day": 1 if snapshot == null else snapshot.day,
		"flags": _flags_to_json({} if snapshot == null else snapshot.flags),
		"protagonist_id": String(protagonist_id),
		"book": book_dict,
	}
	
	if snapshot != null and snapshot.character_book != null:
		book_dict = snapshot.character_book.to_save_dict()
		protagonist_id = snapshot.character_book.protagonist_id
	
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "path": path, "error": "无法写存档文件：%s" % path}
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return {"ok": true, "path": path, "error": ""}


## 读存档，模型版。
##
## [param slot]： 存档槽位编号。
##
## [param model]： 要回灌的游戏模型，传 [code]null[/code] 时只解析不回灌。
##
## 解析成功后调用 [method GameModel.apply_snapshot] 回灌模型，并广播 [member GameModel.snapshot_applied]。[br]
## 返回的 [code]state[/code] 是解析出的全新快照实例，调用方可以直接取数。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var utility := EraApp.get_utility(SaveUtility.NAME) as SaveUtility
## var result: Dictionary = utility.load_into_model(1, EraApp.game_model)
## [/codeblock]
##
## [color=red][i]✗Error: 返回 [code]{ok: false, state: null, error, warnings}[/code]，失败时模型不会被改动。[/i][/color]
func load_into_model(slot: int, model: GameModel) -> Dictionary:
	var result := load_snapshot(slot)
	if bool(result.get("ok", false)) and model != null:
		model.apply_snapshot(result["state"])
	return result


## 读存档，快照版。
##
## [param slot]： 存档槽位编号。
##
## 只解析不回灌，命令层与测试共用。[br]
## 读取采用宽容策略，缺失补默认，未知键汇总成警告，这些警告同时 push_warning。[br]
## 版本低于 [constant MIN_SUPPORTED] 的存档会被拒载，返回的 [code]state[/code] 是全新实例。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var utility := EraApp.get_utility(SaveUtility.NAME) as SaveUtility
## var result: Dictionary = utility.load_snapshot(1)
## var state: GameSnapshot = result.get("state")
## [/codeblock]
##
## [color=red][i]✗Error: 返回 [code]{ok: false, state: null, error, warnings}[/code]，error 常见的是存档不存在、不是合法 JSON、版本过旧。[/i][/color]
func load_snapshot(slot: int) -> Dictionary:
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		return _fail("存档不存在：%s" % path)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		return _fail("存档损坏（不是合法 JSON）：%s" % path)
	var save_dict: Dictionary = parsed

	# 版本检查：过旧拒载；缺 save_version 视为 0。
	var save_version := int(save_dict.get("save_version", 0))
	if save_version < MIN_SUPPORTED:
		return _fail("存档版本过旧（v%d < 最低支持 v%d），拒绝载入：%s" % [save_version, MIN_SUPPORTED, path])

	var warnings: Array[String] = []
	if save_version > SAVE_VERSION:
		warnings.append("存档版本 v%d 比当前 v%d 新，按宽容模式继续读取" % [save_version, SAVE_VERSION])
	for key in save_dict:
		if not KNOWN_KEYS.has(String(key)):
			warnings.append("未知存档键「%s」，已忽略" % key)

	var state := GameSnapshot.new()
	state.day = int(save_dict.get("day", 1))
	var flags_value: Variant = save_dict.get("flags", {})
	if flags_value is Dictionary:
		state.flags = _flags_from_json(flags_value)
	else:
		warnings.append("存档 flags 不是字典，已重置为空")

	var book := CharacterBook.new()
	if save_dict.has("book"):
		if save_dict["book"] is Dictionary:
			warnings.append_array(book.apply_save_dict(save_dict["book"]))
		else:
			warnings.append("存档 book 不是字典，使用空角色表")
	else:
		warnings.append("存档缺少 book，使用空角色表")
	if save_dict.has("protagonist_id"):
		var saved_protagonist := StringName(String(save_dict["protagonist_id"]))
		if book.find(saved_protagonist) != null:
			book.protagonist_id = saved_protagonist
		else:
			warnings.append("存档主角「%s」不在角色表中，保持「%s」" % [saved_protagonist, book.protagonist_id])
	state.character_book = book
	_call_fixups(book, save_version)

	if not warnings.is_empty():
		push_warning("SaveUtility（槽位 %d）宽容读取 %d 条：\n- %s" % [slot, warnings.size(), "\n- ".join(warnings)])
	return {"ok": true, "state": state, "error": "", "warnings": warnings}


# 组件可选迁移钩子：实现了 on_load_fixup(old_version) 就调用（未实现零开销）。
static func _call_fixups(book: CharacterBook, old_version: int) -> void:
	for character in book.characters:
		if character == null:
			continue
		for component in character.components:
			if component != null and component.has_method("on_load_fixup"):
				component.call("on_load_fixup", old_version)


static func _fail(message: String) -> Dictionary:
	var no_warnings: Array[String] = []
	return {"ok": false, "state": null, "error": message, "warnings": no_warnings}


static func _flags_to_json(flags: Dictionary) -> Dictionary:
	var out := {}
	for key in flags:
		out[String(key)] = int(flags[key])
	return out


static func _flags_from_json(flags: Dictionary) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for key in flags:
		out[StringName(String(key))] = int(flags[key])
	return out
