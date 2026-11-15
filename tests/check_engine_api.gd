extends Node
## CheckEngineApi, 校验引擎 API 与上游能力对齐
##
## 覆盖：GameModel 状态真源 + to_snapshot 快照 + set_character_book、player/find_character/current_target、
## 口上会话态（KojoSystem.current_speaker/current_extras）与 TARGET 联动恢复、
## GameSnapshot day/flags、CharacterBook 信号与存档字典、
## SaveUtility JSON 存档（往返/版本门禁/宽容读取）、CharaCsvLoader 三样例、
## FlagTableComponent 行为与信号。
## 成功打印 CHECK OK 并退出码 0；失败打印 CHECK FAIL 并退出码 1。

const KOJO_TRES := preload("res://scripts/content/kojo/女儿_kojo.tres")
const CHARA_DIR := "res://tests/fixtures/chara"


class TargetProbeBook extends KojoBook:
	## 测试替身：记录口上执行瞬间的 KojoSystem 会话态 + GameModel 当前目标。
	var speaker_at_call: Character
	var player_at_call: Character
	var target_at_call: Character


	func _build() -> void:
		register(&"probe", _probe)


	func _probe() -> Variant:
		var kojo := EraApp.kojo_system
		var game := EraApp.game_model
		speaker_at_call = kojo.current_speaker
		player_at_call = game.player()
		target_at_call = game.current_target
		return "probe-ok"


func _ready() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame

	# ---------- 1) 快照类型 GameSnapshot 默认值；状态真源是 GameModel ----------
	var fresh_state := GameSnapshot.new()
	if fresh_state.day != 1:
		failures.append("GameSnapshot.day 默认应为 1，实际 %d" % fresh_state.day)
	fresh_state.flags[&"mood"] = 3
	if int(fresh_state.flags.get(&"mood", 0)) != 3:
		failures.append("GameSnapshot.flags 应可按 StringName 键读写")
	var game := EraApp.get_model(GameModel.NAME) as GameModel
	if game == null:
		failures.append("EraAppArchitecture 没有注册 GameModel")
	elif game.day != 1:
		failures.append("GameModel.day 初始应为 1，实际 %d" % game.day)
	var snapshot := game.to_snapshot()
	if snapshot == null or not (snapshot is GameSnapshot):
		failures.append("GameModel.to_snapshot() 应返回 GameSnapshot 快照")
	game.set_day(5)
	if game.day != 5:
		failures.append("GameModel.set_day 后 day 应为 5，实际 %d" % game.day)
	if game.to_snapshot().day != 5:
		failures.append("GameModel.to_snapshot() 应反映新 day")
	game.set_day(1)

	# ---------- 2) 组装角色表 + 角色样例 ----------
	var player := Character.new()
	player.id = &"player"
	player.display_name = "你"
	player.callname = "你"
	var daughter := Character.new()
	daughter.id = &"daughter"
	daughter.display_name = "阿丽丝"
	daughter.callname = "小丽丝"
	var daughter_life := LifeComponent.new()
	daughter_life.value = 90
	daughter.add_component(daughter_life)
	var daughter_relations := RelationComponent.new()
	daughter_relations.set_callname_for(&"player", "爸爸")
	daughter.add_component(daughter_relations)
	var probe_book := TargetProbeBook.new()
	var daughter_kojo := KojoComponent.new()
	daughter_kojo.book = probe_book
	daughter.add_component(daughter_kojo)
	var maid := Character.new()
	maid.id = &"maid"
	maid.display_name = "小梅"
	maid.callname = "梅姐"

	var book := CharacterBook.new()
	book.add(player)
	book.add(daughter)
	book.add(maid)
	EraApp.game_model.set_character_book(book)
	if game.character_book != book:
		failures.append("角色簿应替换 GameModel.character_book")
	if game.find_character(&"daughter") != daughter:
		failures.append("game.find_character 应能查到女儿")

	# ---------- 3) GameModel 数据访问：player / find_character / current_target ----------
	if game.player() != player:
		failures.append("game.player() 应返回角色簿 protagonist_id 绑定的主角")
	game.set_protagonist(&"daughter")
	if game.player() != daughter:
		failures.append("player() 应实时跟随角色簿主角（set_protagonist 后应返回女儿）")
	if game.character_book.protagonist_id != &"daughter":
		failures.append("set_protagonist 应改到角色簿真源上")
	if game.protagonist_id != &"daughter":
		failures.append("GameModel.protagonist_id 应镜像角色簿主角")
	game.character_book.set_protagonist(&"player")
	if game.player() != player or game.protagonist_id != &"player":
		failures.append("直接调用角色簿 set_protagonist 后 player()/protagonist_id 应同步")
	if game.find_character(&"daughter") != daughter:
		failures.append("find_character(&“daughter”) 应找到女儿")
	if game.find_character(&"missing") != null:
		failures.append("find_character 查无此人应返回 null")
	game.set_target(daughter)
	if game.current_target != daughter:
		failures.append("set_target(daughter) 后 current_target 应为女儿")
	game.set_target(null)
	if game.current_target != null:
		failures.append("set_target(null) 后 current_target 应为 null")

	# ---------- 4) kojo：会话态 + TARGET 联动（结束后全恢复） ----------
	var kojo := EraApp.kojo_system
	game.set_target(maid)
	var probe_result: Variant = await EraApp.send_command(PlayKojoCommand.new(daughter, &"probe", {"k": 1}))
	if probe_result != "probe-ok":
		failures.append("kojo 探针应返回 probe-ok，实际 %s" % str(probe_result))
	if probe_book.speaker_at_call != daughter:
		failures.append("口上执行期间 KojoSystem.current_speaker 应为说话人（女儿）")
	if probe_book.player_at_call != player:
		failures.append("口上执行期间 game_model.player() 应为主角")
	if probe_book.target_at_call != daughter:
		failures.append("口上执行期间 game_model.current_target 应等于 speaker")
	if game.current_target != maid:
		failures.append("kojo 结束后应恢复原 current_target")
	if kojo.current_speaker != null:
		failures.append("kojo 结束后 current_speaker 应恢复为 null")
	if not kojo.current_extras.is_empty():
		failures.append("kojo 结束后 current_extras 应恢复为空")
	# 称呼方向：Character.name_for 自带 null 回退（取代旧 speaker_name/listener_name）
	if daughter.name_for(player) != "爸爸":
		failures.append("女儿对玩家的称呼应为“爸爸”，实际 %s" % daughter.name_for(player))
	if player.name_for(daughter) != "小丽丝":
		failures.append("玩家对女儿的称呼应回退默认称呼“小丽丝”，实际 %s" % player.name_for(daughter))
	if daughter.name_for(null) != "-":
		failures.append("name_for(null) 应返回“-”")

	# ---------- 6) CharacterBook：信号 / find_by_name / add_all / set_protagonist / remove ----------
	var sbook := CharacterBook.new()
	var added: Array[Character] = []
	var removed: Array[Character] = []
	var protagonist_events: Array = []
	sbook.character_added.connect(func(c: Character): added.append(c))
	sbook.character_removed.connect(func(c: Character): removed.append(c))
	sbook.protagonist_changed.connect(func(old_id: StringName, new_id: StringName): protagonist_events.append([old_id, new_id]))
	var char_a := Character.new()
	char_a.id = &"a"
	char_a.display_name = "甲"
	char_a.callname = "小甲"
	var char_a2 := Character.new()
	char_a2.id = &"a"
	char_a2.display_name = "甲替身"
	var char_b := Character.new()
	char_b.id = &"b"
	char_b.display_name = "乙"
	var char_c := Character.new()
	char_c.id = &"c"
	char_c.display_name = "丙"
	sbook.add(char_a)
	if added.size() != 1 or added[0] != char_a:
		failures.append("add 应发 character_added")
	sbook.add(char_a2)
	if removed.size() != 1 or removed[0] != char_a:
		failures.append("同 id 替换应发 character_removed（旧角色）")
	if added.size() != 2 or added[1] != char_a2:
		failures.append("同 id 替换应发 character_added（新角色）")
	if sbook.find(&"a") != char_a2 or sbook.all().size() != 1:
		failures.append("同 id 替换后 find 应返回新角色")
	if sbook.remove(&"c") != null:
		failures.append("remove 不存在的角色应返回 null")
	sbook.add_all([char_b, char_c])
	if sbook.all().size() != 3:
		failures.append("add_all 应加入两个角色，实际 %d 个" % sbook.all().size())
	if sbook.remove(&"c") != char_c or sbook.find(&"c") != null:
		failures.append("remove 应移除并返回角色")
	if removed.size() != 2 or removed[1] != char_c:
		failures.append("remove 应发 character_removed")
	if sbook.find_by_name("乙") != char_b:
		failures.append("find_by_name 应按真名查到乙")
	if sbook.find_by_name("小甲") != null:
		failures.append("被替换角色的旧称呼不应再查到")
	char_a2.callname = "大甲"
	if sbook.find_by_name("大甲") != char_a2:
		failures.append("find_by_name 应按称呼查到甲替身")
	if sbook.find_by_name("不存在") != null:
		failures.append("find_by_name 查无应返回 null")
	sbook.set_protagonist(&"b")
	if sbook.protagonist_id != &"b" or protagonist_events.size() != 1 or protagonist_events[0][1] != &"b":
		failures.append("set_protagonist 应改绑并发信号")
	sbook.set_protagonist(&"ghost")
	if sbook.protagonist_id != &"b" or protagonist_events.size() != 1:
		failures.append("set_protagonist 遇未知 id 应保持原值且不发信号")

	# ---------- 7) FlagTableComponent：行为 + 信号 ----------
	var flag_component := FlagTableComponent.new()
	if flag_component.get_display_name() != "标记":
		failures.append("FlagTableComponent 显示名应为“标记”，实际 %s" % flag_component.get_display_name())
	var flag_signals: Array[StringName] = []
	flag_component.component_changed.connect(func(what: StringName): flag_signals.append(what))
	flag_component.set_flag(&"trust", 10)
	if flag_component.get_flag(&"trust") != 10:
		failures.append("set/get_flag 基本读写不对")
	if flag_component.get_flag(&"missing") != 0 or flag_component.get_flag(&"missing", 7) != 7:
		failures.append("get_flag 缺省值不对")
	if flag_component.add_flag(&"trust", 5) != 15:
		failures.append("add_flag 应返回新值 15")
	flag_component.set_flag(&"trust", 15)
	if flag_signals.size() != 2:
		failures.append("值不变时 set_flag 不应重复发信号，实际 %d 次" % flag_signals.size())
	var bad_signals := 0
	for what in flag_signals:
		if what != &"values":
			bad_signals += 1
	if bad_signals != 0:
		failures.append("FlagTableComponent 信号应携带 &“values”")

	# ---------- 8) CharacterBook 存档字典：JSON 纯净往返 ----------
	var save_book := CharacterBook.new()
	var roundtrip := Character.new()
	roundtrip.id = &"roundtrip"
	roundtrip.display_name = "往返"
	roundtrip.callname = "往返酱"
	var rt_life := LifeComponent.new()
	rt_life.value = 33
	rt_life.max_value = 77
	roundtrip.add_component(rt_life)
	var rt_relations := RelationComponent.new()
	rt_relations.set_relation_to(&"player", 44)
	rt_relations.set_callname_for(&"player", "主人")
	roundtrip.add_component(rt_relations)
	var rt_kojo := KojoComponent.new()
	rt_kojo.book = KOJO_TRES
	rt_kojo.bump_counter(&"daily")
	rt_kojo.bump_counter(&"daily")
	rt_kojo.set_event_enabled(&"morning", false)
	roundtrip.add_component(rt_kojo)
	var rt_flags := FlagTableComponent.new()
	rt_flags.set_flag(&"mood", 7)
	roundtrip.add_component(rt_flags)
	save_book.add(roundtrip)
	save_book.protagonist_id = &"roundtrip"
	var save_dict := save_book.to_save_dict()
	var save_json := JSON.stringify(save_dict)
	if save_dict.characters.size() != 1:
		failures.append("to_save_dict.characters 应有 1 个角色")
	if save_json.contains("Resource#"):
		failures.append("to_save_dict 应 JSON 纯净（不应残留 Resource 引用）：%s" % save_json.substr(0, 120))
	var restored_book := CharacterBook.new()
	restored_book.apply_save_dict(JSON.parse_string(save_json))
	var restored := restored_book.find(&"roundtrip")
	if restored == null:
		failures.append("apply_save_dict 后应能找到 roundtrip")
	else:
		if restored.display_name != "往返" or restored.callname != "往返酱":
			failures.append("往返后名字/称呼不对：%s / %s" % [restored.display_name, restored.callname])
		var restored_life := restored.get_component(LifeComponent) as LifeComponent
		if restored_life == null or restored_life.value != 33 or restored_life.max_value != 77:
			failures.append("往返后生命字段不对：%s" % str({"value": restored_life.value if restored_life else null, "max": restored_life.max_value if restored_life else null}))
		var restored_relations := restored.get_component(RelationComponent) as RelationComponent
		if restored_relations == null or restored_relations.relation_to(&"player") != 44 or restored_relations.callname_for(&"player") != "主人":
			failures.append("往返后关系条目不对：relation=%s callname=%s" % [str(restored_relations.relation_to(&"player")) if restored_relations else "无组件", restored_relations.callname_for(&"player") if restored_relations else "无组件"])
		var restored_kojo := restored.get_component(KojoComponent) as KojoComponent
		if restored_kojo == null or restored_kojo.counter(&"daily") != 2 or restored_kojo.is_event_enabled(&"morning") != false:
			failures.append("往返后口上计数/开关不对")
		elif restored_kojo.book != KOJO_TRES:
			failures.append("往返后静态口上书引用应还原为同一资源")
		var restored_flags := restored.get_component(FlagTableComponent) as FlagTableComponent
		if restored_flags == null or restored_flags.get_flag(&"mood") != 7:
			failures.append("往返后标记表不对")
		if restored_book.protagonist_id != &"roundtrip":
			failures.append("往返后主角 id 不对：%s" % str(restored_book.protagonist_id))

	# ---------- 9) SaveUtility：往返 / 版本门禁 / 宽容读取 ----------
	var save_util := EraApp.get_utility(SaveUtility.NAME) as SaveUtility
	var slot_state := GameSnapshot.new()
	slot_state.day = 12
	slot_state.flags[&"gold"] = 3
	slot_state.character_book = save_book
	var save_result := save_util.save_snapshot(91, slot_state)
	if not bool(save_result.get("ok", false)):
		failures.append("save_to 应成功：%s" % str(save_result))
	elif not FileAccess.file_exists("user://save_slot91.json"):
		failures.append("save_to 应写出 user://save_slot91.json")
	var load_result := save_util.load_snapshot(91)
	if not bool(load_result.get("ok", false)):
		failures.append("load_from 往返应成功：%s" % str(load_result.get("error", "")))
	else:
		var loaded_state: GameSnapshot = load_result["state"]
		if loaded_state.day != 12:
			failures.append("往返后天数不对：%d" % loaded_state.day)
		if int(loaded_state.flags.get(&"gold", 0)) != 3:
			failures.append("往返后全局 flags 不对：%s" % str(loaded_state.flags))
		var loaded_life := loaded_state.character_book.find(&"roundtrip").get_component(LifeComponent) as LifeComponent
		if loaded_life == null or loaded_life.value != 33:
			failures.append("往返后角色生命不对")
		if loaded_state.character_book.protagonist_id != &"roundtrip":
			failures.append("往返后主角不对")
	# 版本门禁：旧版本与缺版本号都拒载
	_write_slot(92, JSON.stringify({"save_version": 0, "min_supported": 1, "day": 3}))
	var gate_result := save_util.load_snapshot(92)
	if bool(gate_result.get("ok", true)) or String(gate_result.get("error", "")).is_empty():
		failures.append("版本过旧应拒载并返回错误文案，实际 %s" % str(gate_result))
	_write_slot(92, JSON.stringify({"min_supported": 1, "day": 3}))
	gate_result = save_util.load_snapshot(92)
	if bool(gate_result.get("ok", true)):
		failures.append("缺 save_version 应视为过旧拒载")
	var missing_result := save_util.load_snapshot(95)
	if bool(missing_result.get("ok", true)) or String(missing_result.get("error", "")).is_empty():
		failures.append("读不存在的槽位应返回 ok=false")
	# 宽容读取：未知键汇总警告、未知组件跳过、坏字段忽略、缺失补默认
	var tolerant_payload := {
		"save_version": 1,
		"min_supported": 1,
		"mystery": true,
		"day": 7,
		"flags": {"a": 2},
		"protagonist_id": "t1",
		"book": {"characters": [
			{"id": "t1", "display_name": "T", "callname": "t", "components": {
				"NoSuchComponent": {"x": 1},
				"LifeComponent": {"value": 55, "bogus_field": "zz"},
			}},
		], "protagonist_id": "t1"},
	}
	_write_slot(93, JSON.stringify(tolerant_payload))
	var tolerant_result := save_util.load_snapshot(93)
	if not bool(tolerant_result.get("ok", false)):
		failures.append("宽容读取应成功：%s" % str(tolerant_result.get("error", "")))
	else:
		var warnings: Array = tolerant_result.get("warnings", [])
		var joined := " | ".join(warnings)
		if not joined.contains("NoSuchComponent") or not joined.contains("mystery"):
			failures.append("未知组件与未知键都应进警告汇总：%s" % joined)
		var t_state: GameSnapshot = tolerant_result["state"]
		if t_state.day != 7 or int(t_state.flags.get(&"a", 0)) != 2:
			failures.append("宽容读取的天数/flags 不对")
		var t_char := t_state.character_book.find(&"t1")
		var t_life := t_char.get_component(LifeComponent) as LifeComponent if t_char != null else null
		if t_life == null or t_life.value != 55:
			failures.append("JSON 整数被解析为 float 后仍应还原为 55，实际 %s" % str(t_life.value if t_life else "无组件"))
	_write_slot(94, JSON.stringify({"save_version": 1, "min_supported": 1}))
	var minimal_result := save_util.load_snapshot(94)
	if not bool(minimal_result.get("ok", false)):
		failures.append("最小存档应宽容读取成功")
	else:
		var m_state: GameSnapshot = minimal_result["state"]
		if m_state.day != 1 or not m_state.flags.is_empty() or m_state.character_book.all().size() != 0:
			failures.append("最小存档应补默认 day=1 / 空 flags / 空角色表")
		if (minimal_result.get("warnings", []) as Array).is_empty():
			failures.append("缺 book 应产生宽容警告")

	# ---------- 10) CharaCsvLoader：三个样例 ----------
	var chara_list: Array[Character] = CharaCsvLoader.load_dir(CHARA_DIR)
	if chara_list.size() != 3:
		failures.append("load_dir 应加载 3 个角色（含子目录），实际 %d：%s" % [chara_list.size(), _ids_text(chara_list)])
	var csv_daughter := _find_char(chara_list, &"daughter")
	var csv_maid := _find_char(chara_list, &"maid")
	var csv_guard := _find_char(chara_list, &"guard")
	if csv_daughter == null or csv_maid == null or csv_guard == null:
		failures.append("load_dir 应包含 daughter / maid / guard")
	else:
		if csv_daughter.display_name != "阿丽丝" or csv_daughter.callname != "小丽丝":
			failures.append("CSV 女儿名字/称呼不对：%s / %s" % [csv_daughter.display_name, csv_daughter.callname])
		var csv_life := csv_daughter.get_component(LifeComponent) as LifeComponent
		if csv_life == null or csv_life.value != 80 or csv_life.max_value != 120:
			failures.append("CSV 女儿生命字段不对")
		var csv_flags := csv_daughter.get_component(FlagTableComponent) as FlagTableComponent
		if csv_flags == null or csv_flags.get_flag(&"cute") != 5 or csv_flags.get_flag(&"anger") != 2:
			failures.append("CSV 女儿 flag 行不对")
		elif csv_flags.get_flag(&"unset") != 0:
			failures.append("CSV flag 未设键应返回 0")
		var csv_stamina := csv_maid.get_component(StaminaComponent) as StaminaComponent
		if csv_maid.display_name != "小梅" or csv_stamina == null or csv_stamina.value != 70:
			failures.append("CSV 女仆样例不对（未知行不应中断加载）")
		var csv_energy := csv_guard.get_component(EnergyComponent) as EnergyComponent
		if csv_energy == null or csv_energy.value != 55 or csv_energy.max_value != 90:
			failures.append("CSV 门卫同组件多行应合并（value=55 且 max_value=90）")
	var empty_list: Array[Character] = CharaCsvLoader.load_dir("res://tests/fixtures/chara_missing")
	if not empty_list.is_empty():
		failures.append("不存在的目录应返回空数组")

	# ---------- 收尾 ----------
	if failures.is_empty():
		print("CHECK OK")
		get_tree().quit(0)
	else:
		print("CHECK FAIL")
		for failure in failures:
			print("  - ", failure)
		get_tree().quit(1)


func _write_slot(slot: int, text: String) -> void:
	var file := FileAccess.open("user://save_slot%d.json" % slot, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()


func _ids_text(chara_list: Array[Character]) -> String:
	var ids: Array[String] = []
	for entry in chara_list:
		if entry != null:
			ids.append(String(entry.id))
	return ", ".join(ids)


func _find_char(chara_list: Array[Character], id: StringName) -> Character:
	for entry in chara_list:
		if entry != null and entry.id == id:
			return entry
	return null
