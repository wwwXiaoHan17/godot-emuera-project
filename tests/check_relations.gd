extends Node
## 校验关系组件的方向性、范围夹取、变更通知和序列化往返。

var _field_changes: Array[StringName] = []


func _ready() -> void:
	var failures: Array[String] = []

	var player_rel := RelationComponent.new()
	player_rel.set_relation(&"daughter", 50)
	var daughter_rel := RelationComponent.new()
	daughter_rel.set_relation(&"player", 20)
	if player_rel.get_relation(&"daughter") != 50 or daughter_rel.get_relation(&"player") != 20:
		failures.append("关系应具有方向性")

	daughter_rel.field_changed.connect(func(field: StringName): _field_changes.append(field))
	daughter_rel.set_relation(&"player", 999)
	if daughter_rel.get_relation(&"player") != 100:
		failures.append("好感上限夹取失败")
	daughter_rel.add_relation(&"player", -1000)
	if daughter_rel.get_relation(&"player") != 0:
		failures.append("好感下限夹取失败")
	daughter_rel.set_relation(&"player", 0)
	daughter_rel.set_call_name(&"player", "哥哥")
	daughter_rel.set_call_name(&"player", "哥哥")
	if _field_changes != [&"relations", &"relations", &"call_name"]:
		failures.append("字段变化通知次数或字段名不对：%s" % str(_field_changes))

	var save_from := RelationComponent.new()
	save_from.set_relation(&"player", 42)
	save_from.set_call_name(&"player", "主人")
	save_from.set_relation(&"maid", 7)
	save_from.min_value = 10
	save_from.max_value = 90
	var restored := RelationComponent.new()
	restored.apply_fields(JSON.parse_string(JSON.stringify(save_from.to_fields())))
	if restored.get_relation(&"player") != 42 or restored.get_call_name(&"player") != "主人" \
			or restored.get_relation(&"maid") != 7 or restored.max_value != 90:
		failures.append("关系 JSON 序列化往返失败：%s" % str(restored.to_fields()))
	restored.relations[0].relation = 99
	if save_from.get_relation(&"player") != 42:
		failures.append("apply_fields 重建的条目不应共享引用")

	if failures.is_empty():
		print("CHECK OK")
		get_tree().quit(0)
	else:
		print("CHECK FAIL")
		for failure in failures:
			print("  - ", failure)
		get_tree().quit(1)
