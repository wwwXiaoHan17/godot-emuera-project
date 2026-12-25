class_name LoadGameCommand extends AbstractCommand
## 读档回灌命令。
##
## 先让 [SaveUtility] 解析存档文件，解析成功后再组合全局标记、天数与角色表的 Command 写回 [GameModel]。[br]
## 解析失败时不修改任何游戏数据，返回字典里的 [code]ok[/code] 为 false。

var _slot: int


func _init(slot: int) -> void:
	_slot = slot


## 执行读档与回灌，返回带 ok 和 error 字段的结果字典。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var result: Dictionary = await EraApp.send_command(LoadGameCommand.new(1))
## if not bool(result.get("ok", false)):
## 	print(result.get("error", "读档失败"))
## [/codeblock]
func execute():
	var save_utility := get_utility(SaveUtility.NAME) as SaveUtility
	var game_model := get_model(GameModel.NAME) as GameModel
	var result: Dictionary = save_utility.load_game(_slot)
	var loaded_flags: Dictionary = {}
	var old_keys: Array = []
	var day_value := 1
	var table: CharacterTable = null
	if not bool(result.get("ok", false)):
		return result

	loaded_flags = result.get("flags", {})
	old_keys = game_model.flags.keys()
	for key in old_keys:
		if not loaded_flags.has(key):
			await architecture.send_command(RemoveFlagCommand.new(StringName(str(key))))
	for key in loaded_flags:
		await architecture.send_command(SetFlagCommand.new(StringName(str(key)), int(loaded_flags[key])))

	day_value = maxi(1, int(result.get("day", 1)))
	await architecture.send_command(SetDayCommand.new(day_value))

	table = result.get("table") as CharacterTable
	await architecture.send_command(SetCharacterTableCommand.new(table))
	return result
