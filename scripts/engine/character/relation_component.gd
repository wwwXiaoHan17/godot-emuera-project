class_name RelationComponent
extends EraCharacterComponent
## 关系组件。
##
## 同时保存“我”对“别人”的关系数据和规则。[br]
## 关系数据包括好感值和定向称呼，规则包括范围、夹取和通知。[br]
## 没有关系概念的角色不安装这个组件。
##
## 关系修改统一走这里，不再有绕过范围和通知的 Character 方法。

## 关系值实际变化时发出；[param target] 是目标角色 id。
signal relation_changed(target: StringName, value: int)
## 定向称呼实际变化时发出；[param target] 是目标角色 id，[param value] 是新称呼。
signal callname_changed(target: StringName, value: String)

## “我”对“别人”的出边关系。
@export var relations: Array[RelationEntry] = []
@export var min_value: int = 0
@export var max_value: int = 100


func _init() -> void:
	display_name = "关系"


func _find(other: StringName) -> RelationEntry:
	for entry in relations:
		if entry != null and entry.target == other:
			return entry
	return null


## 读取我对 [param other] 的好感值，没有关系条目时返回 0。
##
## [param other]： 目标角色的 id，例如 [code]&"player"[/code]。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 女儿 := EraApp.game_model.find_character(&"daughter")
## var 关系 := 女儿.get_component(RelationComponent) as RelationComponent
## var 好感 := 关系.relation_to(&"player")
## [/codeblock]
func relation_to(other: StringName) -> int:
	var entry := _find(other)
	return entry.relation if entry != null else 0


## 设置我对 [param other] 的好感值，没有条目时自动新建，值变化时发 [signal relation_changed] 并标记组件变更。
##
## [param other]： 目标角色的 id，例如 [code]&"player"[/code]。
##
## [param value]： 新的好感值，写入前夹到 [member min_value] 与 [member max_value] 之间。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 女儿 := EraApp.game_model.find_character(&"daughter")
## var 关系 := 女儿.get_component(RelationComponent) as RelationComponent
## 关系.set_relation_to(&"player", 50)
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 超出范围的值会被静默夹取，不会报错，也不会保留传入值。[/i][/color]
func set_relation_to(other: StringName, value: int) -> void:
	var clamped := clampi(value, min_value, max_value)
	var entry := _find(other)
	var old := entry.relation if entry != null else 0
	if entry == null:
		entry = RelationEntry.new()
		entry.target = other
		relations.append(entry)
	entry.relation = clamped
	if old != clamped:
		_emit_changed(&"relations", old, clamped)
		relation_changed.emit(other, clamped)
		_mark_changed(&"relations")


## 增减我对 [param other] 的好感值，返回增减后的当前值。
##
## [param other]： 目标角色的 id，例如 [code]&"player"[/code]。
##
## [param delta]： 增减量，负数表示减少。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 女儿 := EraApp.game_model.find_character(&"daughter")
## var 关系 := 女儿.get_component(RelationComponent) as RelationComponent
## var 好感 := 关系.add_relation(&"player", 5)
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 增减结果同样夹在 [member min_value] 与 [member max_value] 之间，一次加太多只会停在边界。[/i][/color]
func add_relation(other: StringName, delta: int) -> int:
	set_relation_to(other, relation_to(other) + delta)
	return relation_to(other)


## 读取我对 [param other] 的定向称呼，没有设置时返回空串，显示时的回退由 [method Character.name_for] 处理。
##
## [param other]： 目标角色的 id，例如 [code]&"player"[/code]。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 女儿 := EraApp.game_model.find_character(&"daughter")
## var 关系 := 女儿.get_component(RelationComponent) as RelationComponent
## var 称呼 := 关系.callname_for(&"player")
## [/codeblock]
func callname_for(other: StringName) -> String:
	var entry := _find(other)
	return entry.callname if entry != null else ""


## 设置我对 [param other] 的定向称呼，值变化时发 [signal callname_changed] 并标记组件变更，通知方式与 [method set_relation_to] 对称。
##
## [param other]： 目标角色的 id，例如 [code]&"player"[/code]。
##
## [param value]： 新的定向称呼，空串表示取消定向称呼。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 女儿 := EraApp.game_model.find_character(&"daughter")
## var 关系 := 女儿.get_component(RelationComponent) as RelationComponent
## 关系.set_callname_for(&"player", "爸爸")
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 只改我对目标的称呼，不改目标自己的默认称呼。[/i][/color]
func set_callname_for(other: StringName, value: String) -> void:
	var entry := _find(other)
	var old := entry.callname if entry != null else ""
	if entry == null:
		entry = RelationEntry.new()
		entry.target = other
		relations.append(entry)
	entry.callname = value
	if old != value:
		_emit_changed(&"callname", old, value)
		callname_changed.emit(other, value)
		_mark_changed(&"callname")


## 把关系组件收成纯数据字典，关系条目降为 [code]{target, relation, callname}[/code] 字典数组。
##
## 白名单轨拒收 Object 元素，所以 Resource 条目在这里先降成纯数据，其余成员仍按基类白名单口径收集。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 关系 := RelationComponent.new()
## 关系.set_relation_to(&"player", 42)
## var 字段 := 关系.to_fields()
## [/codeblock]
func to_fields() -> Dictionary:
	var out := {
		"display_name": display_name,
		"min_value": min_value,
		"max_value": max_value,
	}
	var entries: Array = []
	for entry in relations:
		if entry != null:
			entries.append({
				"target": entry.target,
				"relation": entry.relation,
				"callname": entry.callname,
			})
	out["relations"] = entries
	return out


## 把纯数据字典写回组件，[member relations] 每条用 [code]new RelationEntry[/code] 重建后整组替换。
##
## [param fields]： 字段字典，其中 [code]relations[/code] 为字典数组，其余成员交给基类白名单口径。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 关系 := RelationComponent.new()
## 关系.apply_fields({
##     "min_value": 0,
##     "max_value": 100,
##     "relations": [
##         {"target": "player", "relation": 42, "callname": "主人"},
##     ],
## })
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： [code]relations[/code] 的条目不是字典或整个值不是数组时都会 push_warning 并跳过重建，重建出的条目不复用入参引用。[/i][/color]
func apply_fields(fields: Dictionary) -> void:
	var incoming: Variant = fields.get("relations", null)
	if incoming == null:
		pass  # 没带 relations 就保持现状
	elif incoming is Array:
		var rebuilt: Array[RelationEntry] = []
		for item in incoming:
			if not (item is Dictionary):
				push_warning("RelationComponent.apply_fields：关系条目不是字典，已跳过（%s）" % str(item))
				continue
			var data: Dictionary = item
			var entry := RelationEntry.new()
			entry.target = StringName(str(data.get("target", &"")))
			entry.relation = int(data.get("relation", 0))
			entry.callname = str(data.get("callname", ""))
			rebuilt.append(entry)
		relations = rebuilt
	else:
		push_warning("RelationComponent.apply_fields：relations 来值不是 Array，已跳过")
	var rest := fields.duplicate()
	rest.erase("relations")
	super.apply_fields(rest)
