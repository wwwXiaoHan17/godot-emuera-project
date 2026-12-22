extends Node
## 校验事件的两种推进语义。
##
## 重启：return get_script() 会新建事件实例，局部变量重置，GameModel 与角色数据保留。[br]
## 局部循环：while 保留同一事件实例，局部变量继续累加。[br]
## player 实时：GameModel.player() 跟随 protagonist_id，同一事件 await 之后再换绑会立刻读到新值。[br]
## 全程用真实的 Era.input() 驱动，不直接调用 run()。[br]
## 成功时打印 CHECK OK 并退出码 0，失败时打印 CHECK FAIL 并退出码 1。

class RestartEvent extends AbstractEraEvent:
	func run() -> GDScript:
		var local_count := 0
		local_count += 1
		Era.clear()
		Era.show(Era.text("restart_local=%d" % local_count))
		var game := EraApp.game_model
		Era.show(Era.text("ctx_player=%s" % game.player().registry_str))
		var daughter := game.find_character(&"daughter")
		var life := daughter.get_component(HealthComponent) as HealthComponent
		var second_visit := life != null and life.value == 90
		if not second_visit and life != null:
			life.hurt(10)
		Era.show(Era.text("life=%d" % (life.value if life != null else -1)))
		if second_visit:
			return null
		Era.show(Era.btn("继续", 0))
		await Era.input()
		return get_script() as GDScript


class LoopEvent extends AbstractEraEvent:
	func run() -> GDScript:
		var local_count := 0
		while true:
			local_count += 1
			Era.clear()
			Era.show(Era.text("loop_local=%d" % local_count))
			var game := EraApp.game_model
			Era.show(Era.text("loop_player=%s" % game.player().registry_str))
			Era.show(Era.text("ctx_char=%s" % game.find_character(&"daughter").registry_str))
			if local_count >= 2:
				return null
			Era.show(Era.btn("继续", 0))
			await Era.input()
		return null


func _ready() -> void:
	var failures: Array[String] = []

	var daughter := Character.new()
	daughter.registry_str = &"daughter"
	daughter.display_name = "阿丽丝"
	daughter.add_component(HealthComponent.new())
	var book := CharacterBook.new()
	book.add(daughter)
	book.protagonist_id = &"daughter"
	# 第二个角色：LoopEvent 启动前把主角改绑到它，验证 player() 实时读 Model
	var you := Character.new()
	you.registry_str = &"player"
	you.display_name = "你"
	you.call_name = "你"
	book.add(you)
	EraApp.game_model.set_character_book(book)

	# 1) 重启：局部计数两次都是 1，生命值从 100 保留为 90
	Era.start(RestartEvent)
	await _wait_rows(3, 120)
	var first := _row_texts()
	if first.size() != 3 or first[0] != "restart_local=1":
		failures.append("重启第一次应打印 restart_local=1，实际 %s" % str(first))
	if not first.has("ctx_player=daughter"):
		failures.append("重启第一次 player() 应为 daughter，实际 %s" % str(first))
	Era._choose(0)
	await _wait_rows(3, 120)
	await get_tree().process_frame
	var second := _row_texts()
	if second.size() != 3 or second[0] != "restart_local=1":
		failures.append("重启后局部计数应重置为 1，实际 %s" % str(second))
	if not second.has("ctx_player=daughter"):
		failures.append("重启后 player() 仍应为 daughter，实际 %s" % str(second))
	if daughter.get_component(HealthComponent) == null or (daughter.get_component(HealthComponent) as HealthComponent).value != 90:
		failures.append("重启应保留生命值 90")
	if not second.has("life=90"):
		failures.append("重启后生命行应为 life=90，实际 %s" % str(second))

	# 2) 局部循环：同一实例，计数从 1 累加到 2
	# 启动前改绑主角：player() 实时读 Model，LoopEvent 第一次读到的应是 player
	EraApp.game_model.set_protagonist(&"player")
	Era.start(LoopEvent)
	await _wait_rows(3, 120)
	var loop_first := _row_texts()
	if loop_first.size() != 3 or loop_first[0] != "loop_local=1":
		failures.append("循环第一次应打印 loop_local=1，实际 %s" % str(loop_first))
	if not loop_first.has("loop_player=player"):
		failures.append("循环第一次 player() 应为改绑后的 player，实际 %s" % str(loop_first))
	if not loop_first.has("ctx_char=daughter"):
		failures.append("循环第一次应能按 id 查到 daughter，实际 %s" % str(loop_first))
	# 同一事件实例里再换绑：await input 后第二次读取 player() 应拿到新值，旧快照语义已删除
	EraApp.game_model.set_protagonist(&"daughter")
	Era._choose(0)
	await _wait_rows(3, 120)
	await get_tree().process_frame
	var loop_second := _row_texts()
	if loop_second.size() != 3 or loop_second[0] != "loop_local=2":
		failures.append("循环应保留局部变量累加到 2，实际 %s" % str(loop_second))
	if not loop_second.has("loop_player=daughter"):
		failures.append("循环第二次 player() 应实时读到换绑后的 daughter，实际 %s" % str(loop_second))
	if not loop_second.has("ctx_char=daughter"):
		failures.append("循环第二次应能按 id 查到 daughter，实际 %s" % str(loop_second))

	if failures.is_empty():
		print("CHECK OK")
		get_tree().quit(0)
	else:
		print("CHECK FAIL")
		for failure in failures:
			print("  - ", failure)
		get_tree().quit(1)


func _wait_rows(target: int, max_frames: int) -> void:
	var guard := 0
	while Era.row_count() < target and guard < max_frames:
		await get_tree().process_frame
		guard += 1


func _row_texts() -> Array[String]:
	var texts: Array[String] = []
	for row in _all_rows():
		var label := row.get_node_or_null("Label") as Label
		if label != null and label.visible:
			texts.append(label.text)
	return texts


func _all_rows() -> Array:
	var rows := get_node_or_null("/root/Era/EraLayer/EraScreen/Margin/Scroll/Rows")
	if rows == null:
		return []
	return rows.get_children()
