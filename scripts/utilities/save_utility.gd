class_name SaveUtility
extends AbstractUtility
## JSON 存档读写工具。
##
## 挂在 QFramework 的 Utility 层，直接读写 [GameModel]。[br]
## 存档文件保存在 user://save_slot编号.json。

const NAME: String = "SaveUtility"
const SAVE_VERSION: int = 2
const MIN_SUPPORTED: int = 2


func get_utility_name() -> String:
	return NAME


func init() -> void:
	pass


## 取指定槽位的存档路径。
##
## [param slot]： 槽位编号。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## print(SaveUtility.slot_path(1))
## [/codeblock]
static func slot_path(slot: int) -> String:
	return "user://save_slot%d.json" % slot


## 把当前 GameModel 写入指定槽位，返回带 ok 字段的结果字典。
##
## [param slot]： 槽位编号。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## EraApp.save_utility.save_game(1)
## [/codeblock]
func save_game(slot: int) -> Dictionary:
	var model := get_model(GameModel.NAME) as GameModel
	var path := slot_path(slot)
	var flags_json := {}
	for key in model.flags:
		flags_json[String(key)] = model.flags[key]
	var characters_json: Array = []
	for character in model.character_table.characters:
		if character != null:
			characters_json.append(_character_to_dict(character))

	var payload := {
		"save_version": SAVE_VERSION,
		"day": model.day,
		"flags": flags_json,
		"protagonist_id": String(model.character_table.protagonist_id),
		"characters": characters_json,
	}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "path": path, "error": "无法写入存档文件"}
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return {"ok": true, "path": path, "error": ""}


## 从指定槽位读档并回灌 GameModel，失败时模型保持不变。
##
## [param slot]： 槽位编号。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var result := EraApp.save_utility.load_game(1)
## print(result.get("ok", false))
## [/codeblock]
func load_game(slot: int) -> Dictionary:
	var model := get_model(GameModel.NAME) as GameModel
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "存档不存在"}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not (json.data is Dictionary):
		return {"ok": false, "error": "存档不是合法 JSON"}
	var data: Dictionary = json.data
	var version := int(data.get("save_version", 0))
	if version < MIN_SUPPORTED:
		return {"ok": false, "error": "存档版本过旧"}

	var table := CharacterTable.new()
	var raw_chars: Variant = data.get("characters", [])
	if raw_chars is Array:
		for item in raw_chars:
			if item is Dictionary:
				var character := _character_from_dict(item)
				if character != null:
					table.add(character)
	var saved_protagonist := StringName(str(data.get("protagonist_id", &"player")))
	if table.find(saved_protagonist) != null:
		table.protagonist_id = saved_protagonist

	var loaded_flags: Dictionary[StringName, int] = {}
	var raw_flags: Variant = data.get("flags", {})
	if raw_flags is Dictionary:
		for key in raw_flags:
			loaded_flags[StringName(str(key))] = int(raw_flags[key])

	model.flags = loaded_flags
	model.current_target = null
	model.set_character_table(table)
	model._set_day(int(data.get("day", 1)))
	return {"ok": true, "error": ""}


func _character_to_dict(character: Character) -> Dictionary:
	var components_json: Array = []
	for component in character.components:
		if component == null or component.get_script() == null:
			continue
		var script_path := String(component.get_script().resource_path)
		if script_path.is_empty():
			continue
		components_json.append({"script": script_path, "fields": component.to_fields()})
	return {
		"id": String(character.id),
		"display_name": character.display_name,
		"call_name": character.call_name,
		"components": components_json,
	}


func _character_from_dict(data: Dictionary) -> Character:
	var character := Character.new()
	character.id = StringName(str(data.get("id", "")))
	character.display_name = str(data.get("display_name", ""))
	character.call_name = str(data.get("call_name", ""))
	var raw_components: Variant = data.get("components", [])
	if raw_components is Array:
		for item in raw_components:
			if not (item is Dictionary):
				continue
			var script_path := str(item.get("script", ""))
			if not ResourceLoader.exists(script_path):
				continue
			var script := load(script_path) as Script
			if script == null or not script.can_instantiate():
				continue
			var component := script.new() as CharacterComponent
			if component == null:
				continue
			var raw_fields: Variant = item.get("fields", {})
			if raw_fields is Dictionary:
				component.apply_fields(raw_fields)
			character.add_component(component)
	return character
