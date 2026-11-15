extends EraEvent
## SelectTalent, 天赋选择
##
## 从 [code]TalentData[/code] Resource 生成多列选择格子：
## - 选择项点击只切自己：选中青色、未选白色、互斥项灰色；
## - 点“确认”把选中的天赋名写进女儿角色的天赋组件，然后进入第 1 天；
## - 点“返回”重新创建角色（回到 [code]new_game[/code]）。
##
## 互斥规则来自每个天赋自己的 [code]conflicts_with[/code]，由本事件负责灰显；
## 引擎只负责“灰色的不能点”。

## 天赋清单单源：格子直接从 TalentListComponent.TALENT_RESOURCES 生成，
## 本事件不再自带一份 preload 列表（清单增删只改组件）。
const NewGame := preload("res://scripts/content/events/event/new_game.gd")
const DayStart := preload("res://scripts/content/events/custom_event/day_start.gd")
const Demo := preload("res://scripts/content/events/custom_event/demo.gd")

var _grid: Variant = null


func run() -> GDScript:
	# 角色表由 new_game 统一装配；这里直接画天赋格子。
	Era.clear()
	Era.print_rule()
	Era.print("天 赋", Era.Style.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	Era.print("可多选；互斥的天赋会变灰。", Era.Style.DIM)
	Era.print_rule()

	# 格子里的编号 = 列表序号 + 1（1~N），跟旧 first_game.tscn 的 [ 1] [ 2] ... 对齐。
	#region 天赋选择格子
	var cells: Array = []
	for i in TalentListComponent.TALENT_RESOURCES.size():
		var talent: TalentData = TalentListComponent.TALENT_RESOURCES[i]
		cells.append(Era.toggle(str(talent.display_name), i + 1, false, false))
	# 占位格：让“确认/返回”另起一行，不和天赋挤在同一行
	cells.append(Era.cell(""))
	cells.append(Era.btn("确认", 9998))
	cells.append(Era.btn("返回", 9999))
	cells.append(Era.cell("选中：青色　　互斥：灰色", Era.Style.DIM))
	var products: Array = await Era.screen(Era.grid(3).child(cells))
	_grid = products[0] if not products.is_empty() else null
	#endregion 天赋选择格子
	if _grid != null:
		_grid.toggled.connect(_on_toggled)

	match await Era.input():
		9998:
			# 把格子里的选中项（编号 = 序号 + 1）还原成天赋名，写进女儿的天赋组件。
			var talents: Array[StringName] = []
			var names: Array[String] = []
			for id in _grid.get_selected():
				var talent: TalentData = TalentListComponent.TALENT_RESOURCES[int(id) - 1]
				talents.append(talent.talent_name)
				names.append(str(talent.display_name))

			var daughter := EraArchitecture.instance.game_model.find_character(&"daughter")
			if daughter != null:
				var talent_component := daughter.get_component(TalentListComponent) as TalentListComponent
				if talent_component != null:
					talent_component.set_talents(talents)

			Era.print(
				"已选天赋：%s" % ("、".join(names) if not names.is_empty() else "（无）"),
				Era.Style.ACCENT
			)
			Era.print("按任意键或点击进入第 1 天。", Era.Style.DIM)
			await Era.wait_key()
			# 先走一段开场剧情（demo），剧情结束再回第 1 天。
			return Demo
		9999:
			return NewGame
		# 这个 _ 的作用是：match 没有任何分支匹配时，函数结尾没有 return 会报
		# “Not all code paths return a value.”，所以补一条空分支兜底。
		_:
			return


## 选择项点击：互斥的天赋要“选中一个、另一个灰掉”。
## 这版只演示一对互斥（幼稚/早熟）；更复杂的规则（分组、上限）以后在这里扩展。
func _on_toggled(id: int, selected: bool) -> void:
	var talent: TalentData = TalentListComponent.TALENT_RESOURCES[id - 1]
	for conflict_name in talent.conflicts_with:
		var other_id := _id_of(conflict_name)
		if other_id == 0:
			continue 
		if selected:
			_grid.set_selected(other_id, false)
			_grid.set_disabled(other_id, true)
		else:
			_grid.set_disabled(other_id, false)


## 天赋名 → 格子编号（1 起）。
func _id_of(talent_name: StringName) -> int:
	for i in TalentListComponent.TALENT_RESOURCES.size():
		if (TalentListComponent.TALENT_RESOURCES[i] as TalentData).talent_name == talent_name:
			return i + 1
	return 0
