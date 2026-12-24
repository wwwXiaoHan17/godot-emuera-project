extends Node
## 校验 QFramework 架构装配、调色板和角色名册装配。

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

	if EraApp.game_model == null:
		failures.append("EraApp.game_model 未注册")
	if EraApp.screen == null:
		failures.append("EraApp.screen 未注册")
	if EraApp.save_utility == null:
		failures.append("EraApp.save_utility 未注册")
	if EraApp.character_utility == null:
		failures.append("EraApp.character_utility 未注册")

	var game: GameModel = EraApp.get_model(GameModel.NAME)
	var day_events: Array = []
	game.day_changed.register(func(v: int): day_events.append(v))
	game._set_day(5)
	if game.day != 5 or day_events != [5]:
		failures.append("day_changed 通知不对：%s" % str(day_events))

	game.set_flag(&"quest", 3)
	if game.get_flag(&"quest") != 3:
		failures.append("GameModel 全局标记读写失败")
	game.remove_flag(&"quest")
	if game.get_flag(&"quest", -1) != -1:
		failures.append("GameModel 全局标记删除失败")

	var table: CharacterTable = EraApp.get_utility(CharacterUtility.NAME).build_table()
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
