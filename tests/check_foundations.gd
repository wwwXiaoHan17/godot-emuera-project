extends Node
## 校验调色板与游戏状态这两个基础部件。
##
## 调色板与游戏状态都是 Resource。[br]
## 成功时打印 CHECK OK 并退出码 0，失败时打印 CHECK FAIL 并退出码 1。

const PaletteScript := preload("res://scripts/engine/ui/era_palette.gd")
const StateScript := preload("res://scripts/engine/data/game_snapshot.gd")


func _ready() -> void:
	var failures: Array[String] = []

	# 1) 调色板：能加载、是 EraPalette、四个颜色合理
	var palette: Resource = load("res://scripts/engine/ui/era_palette.tres")
	if palette == null:
		failures.append("调色板 era_palette.tres 没加载到")
	elif not (palette is PaletteScript):
		failures.append("调色板脚本不是 era_palette.gd")
	else:
		if palette.normal.v < 0.9:
			failures.append("normal 应该是亮色")
		if palette.dim.a >= palette.normal.a:
			failures.append("dim 应该比 normal 暗/透明")
		if palette.accent == palette.normal:
			failures.append("accent 不能和 normal 一样")
		if palette.danger.r <= palette.danger.b:
			failures.append("danger 应该偏红")

	# 2) 状态：角色表存在且初始为空
	var state: GameSnapshot = StateScript.new()
	if state.character_book == null:
		failures.append("GameSnapshot.character_book 不应为 null")
	elif state.character_book.characters.size() != 0:
		failures.append("GameSnapshot.character_book 初始应为空")

	if failures.is_empty():
		print("CHECK OK")
		get_tree().quit(0)
	else:
		print("CHECK FAIL")
		for failure in failures:
			print("  - ", failure)
		get_tree().quit(1)
