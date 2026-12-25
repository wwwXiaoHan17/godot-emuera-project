extends Node
## 校验 QFramework 架构装配、调色板、全局数据命令与角色名册装配。

const PaletteScript := preload("res://scripts/engine/ui/palette.gd")


func _ready() -> void:
	var failures: Array[String] = []

	var palette: Resource = load("res://scripts/engine/ui/palette.tres")
	if palette == null or not (palette is PaletteScript):
		failures.append("调色板没加载到或脚本不对")
	else:
		if palette.normal.v < 0.9:
			failures.append("normal 应该是亮色")
		if palette.dim.a >= palette.normal.a:
			failures.append("dim 应该比 normal 暗")
		if palette.accent == palette.normal:
			failures.append("accent 不能和 normal 一样")
		if palette.danger.r <= palette.danger.b:
			failures.append("danger 应该偏红")

	var game := EraApp.get_model(GameModel.NAME) as GameModel
	var screen := EraApp.get_system(ScreenSystem.NAME) as ScreenSystem
	var save_utility := EraApp.get_utility(SaveUtility.NAME) as SaveUtility
	var character_system := EraApp.get_system(CharacterSystem.NAME) as CharacterSystem
	if game == null:
		failures.append("GameModel 未注册")
	if screen == null:
		failures.append("ScreenSystem 未注册")
	if save_utility == null:
		failures.append("SaveUtility 未注册")
	if character_system == null:
		failures.append("CharacterSystem 未注册")

	var day_events: Array = []
	game.day_changed.register(func(value: int): day_events.append(value))
	await EraApp.send_command(SetDayCommand.new(5))
	if game.day != 5 or day_events != [5]:
		failures.append("SetDayCommand 与 day_changed 通知不对：%s" % str(day_events))

	await EraApp.send_command(SetFlagCommand.new(&"quest", 3))
	if int(await EraApp.send_query(GetFlagQuery.new(&"quest", -1))) != 3:
		failures.append("全局标记 Command/Query 读写失败")
	await EraApp.send_command(RemoveFlagCommand.new(&"quest"))
	if int(await EraApp.send_query(GetFlagQuery.new(&"quest", -1))) != -1:
		failures.append("全局标记删除失败")

	var table: CharacterTable = character_system.build_table()
	if table.find(&"player") == null or table.find(&"Asuna") == null or table.find(&"Hoshino") == null:
		failures.append("角色名册未装配 player、Asuna、Hoshino")
	var asuna := table.find(&"Asuna")
	if asuna != null and not (asuna.get_component(AbstractKojoComponent) is AsunaKojoComponent):
		failures.append("明日奈应带 AsunaKojoComponent，且能按基类 AbstractKojoComponent 取出")

	if failures.is_empty():
		print("CHECK OK")
		get_tree().quit(0)
	else:
		print("CHECK FAIL")
		for failure in failures:
			print("  - ", failure)
		get_tree().quit(1)
