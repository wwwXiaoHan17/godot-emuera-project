class_name RelationComponent
extends CharacterComponent
## 关系组件。
##
## 保存本角色对其他角色的好感值和定向称呼，数值夹在设定范围内。

@export var relations: Array[RelationEntry] = []
@export var min_value: int = 0
@export var max_value: int = 100


func _init() -> void:
	display_name = "关系"


## 读取本角色对目标的好感值，没有关系条目时返回 0。
##
## [param target_id]： 目标角色编号。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## print(relation.get_relation(&"player"))
## [/codeblock]
func get_relation(target_id: StringName) -> int:
	var entry := _find(target_id)
	return entry.relation if entry != null else 0


## 设置本角色对目标的好感值并夹取到范围内。
##
## [param target_id]： 目标角色编号。
##
## [param value]： 新的好感值。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## relation.set_relation(&"player", 50)
## [/codeblock]
func set_relation(target_id: StringName, value: int) -> void:
	var clamped := clampi(value, min_value, max_value)
	var entry := _find(target_id)
	if entry == null:
		entry = RelationEntry.new()
		entry.target = target_id
		relations.append(entry)
	if entry.relation == clamped:
		return
	entry.relation = clamped
	_notify(&"relations")


## 增减好感值并返回新值。
##
## [param target_id]： 目标角色编号。
##
## [param delta]： 增减量。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## relation.add_relation(&"player", 5)
## [/codeblock]
func add_relation(target_id: StringName, delta: int) -> int:
	set_relation(target_id, get_relation(target_id) + delta)
	return get_relation(target_id)


## 读取本角色对目标的定向称呼，未设置时返回空串。
##
## [param target_id]： 目标角色编号。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## print(relation.get_call_name(&"player"))
## [/codeblock]
func get_call_name(target_id: StringName) -> String:
	var entry := _find(target_id)
	return entry.call_name if entry != null else ""


## 设置本角色对目标的定向称呼，传空串取消定向称呼。
##
## [param target_id]： 目标角色编号。
##
## [param value]： 新的称呼。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## relation.set_call_name(&"player", "爸爸")
## [/codeblock]
func set_call_name(target_id: StringName, value: String) -> void:
	var entry := _find(target_id)
	if entry == null:
		entry = RelationEntry.new()
		entry.target = target_id
		relations.append(entry)
	if entry.call_name == value:
		return
	entry.call_name = value
	_notify(&"call_name")


func to_fields() -> Dictionary:
	var out := super.to_fields()
	var entries: Array = []
	for entry in relations:
		if entry != null:
			entries.append({
				"target": entry.target,
				"relation": entry.relation,
				"call_name": entry.call_name,
			})
	out["relations"] = entries
	return out


func apply_fields(fields: Dictionary) -> void:
	var rest := fields.duplicate()
	var incoming: Variant = rest.get("relations", null)
	rest.erase("relations")
	super.apply_fields(rest)
	if incoming is Array:
		var rebuilt: Array[RelationEntry] = []
		for item in incoming:
			if item is Dictionary:
				var entry := RelationEntry.new()
				entry.target = StringName(str(item.get("target", &"")))
				entry.relation = int(item.get("relation", 0))
				entry.call_name = str(item.get("call_name", ""))
				rebuilt.append(entry)
		relations = rebuilt


func _find(target_id: StringName) -> RelationEntry:
	for entry in relations:
		if entry != null and entry.target == target_id:
			return entry
	return null
