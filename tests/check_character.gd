extends Node
## 校验角色组件系统。
##
## 覆盖组件信号、字段序列化往返、类型查找与替换、关系与称呼回退、spawn 深拷贝与角色表。

class SlimeHealthComponent extends HealthComponent:
	pass

class FakeHealthComponent extends CharacterComponent:
	func _init() -> void:
		display_name = "生命"

class BowlComponent extends CharacterComponent:
	@export var plain: int = 0
	@export var pure: Array = []
	@export var holding: Array = []
	@export var names: Array[StringName] = []
	@export var flags: Dictionary[StringName, bool] = {}

class NotAComponent extends RefCounted:
	pass

var _changed: Array[StringName] = []


func _ready() -> void:
	var failures: Array[String] = []

	var life := HealthComponent.new()
	life.field_changed.connect(func(field: StringName): _changed.append(field))
	life.hurt(30)
	life.hurt(1000)
	life.heal(20)
	if life.value != 20 or _changed.size() != 3 or _changed[0] != &"value":
		failures.append("生命扣血回血或 field_changed 通知不对：value=%d count=%d" % [life.value, _changed.size()])
	life.hurt(0)
	if _changed.size() != 3:
		failures.append("数值未变化时不应发 field_changed")

	life.display_name = ""
	if life.get_display_name() != "HealthComponent":
		failures.append("空显示名应回退类名 HealthComponent")
	life.display_name = "生命"

	var slime := SlimeHealthComponent.new()
	var host := Character.new()
	host.add_component(slime)
	if host.get_component(HealthComponent) != slime:
		failures.append("基类类型应能找到子类组件")
	host.add_component(HealthComponent.new())
	if host.components.size() != 1:
		failures.append("同类型身份组件应互相替换，实际 %d 个" % host.components.size())

	host.add_component(FakeHealthComponent.new())
	if host.components.size() != 2:
		failures.append("显示名相同但类型无关的组件应并存")

	var flag_table := CharacterFlagComponent.new()
	flag_table.set_flag(&"trust", 10)
	flag_table.set_flag(&"trust", 15)
	var restored_flags := CharacterFlagComponent.new()
	restored_flags.apply_fields(flag_table.to_fields())
	if restored_flags.get_flag(&"trust") != 15:
		failures.append("标记组件字段往返失败")

	var bowl := BowlComponent.new()
	bowl.plain = 7
	bowl.pure = [1, 2, 3]
	bowl.holding = [1, RefCounted.new()]
	var bowl_fields := bowl.to_fields()
	if bowl_fields.has("holding") or not bowl_fields.has("pure"):
		failures.append("含对象引用的容器应跳过，纯容器应保留")
	(bowl_fields["pure"] as Array).append(4)
	if bowl.pure.size() != 3:
		failures.append("to_fields 的纯容器应是深拷贝")
	var applied_bowl := BowlComponent.new()
	applied_bowl.apply_fields({"plain": 9, "names": ["a", "b"], "flags": {"on": true}})
	applied_bowl.apply_fields({"plain": "不是数字", "不存在": 1})
	if applied_bowl.plain != 9 or applied_bowl.names != [&"a", &"b"] or not applied_bool(applied_bowl.flags.get(&"on", false)):
		failures.append("apply_fields 落值或非法字段跳过失败：%s" % str(applied_bowl.to_fields()))

	var daughter := Character.new()
	daughter.id = &"daughter"
	daughter.display_name = "阿丽丝"
	daughter.call_name = "女儿"
	var relations := RelationComponent.new()
	daughter.add_component(relations)
	relations.set_relation(&"player", 20)
	relations.set_relation(&"player", 20)
	var player := Character.new()
	player.id = &"player"
	player.call_name = "你"
	if daughter.get_name_for(player) != "你":
		failures.append("默认称呼回退失败")
	relations.set_call_name(&"player", "主人")
	if daughter.get_name_for(player) != "主人":
		failures.append("定向称呼优先失败")

	var proto := Character.new()
	proto.id = &"proto"
	proto.add_component(HealthComponent.new())
	var proto_rel := RelationComponent.new()
	proto_rel.set_relation(&"player", 50)
	proto.add_component(proto_rel)
	var instance := proto.spawn(&"instance")
	(instance.get_component(HealthComponent) as HealthComponent).hurt(10)
	(instance.get_component(RelationComponent) as RelationComponent).add_relation(&"player", 10)
	if (proto.get_component(HealthComponent) as HealthComponent).value != 100:
		failures.append("spawn 后改实例生命不应影响原型")
	if (proto.get_component(RelationComponent) as RelationComponent).get_relation(&"player") != 50:
		failures.append("spawn 后改实例关系不应影响原型")

	var table := CharacterTable.new()
	table.add(player)
	table.add(daughter)
	if table.characters.size() != 2 or table.find(&"daughter") != daughter:
		failures.append("角色表 add/find 失败")
	table.set_protagonist(&"daughter")
	if table.protagonist_id != &"daughter":
		failures.append("角色表 set_protagonist 失败")
	table.remove(&"daughter")
	if table.find(&"daughter") != null or table.characters.size() != 1:
		failures.append("角色表 remove 失败")

	var ga := Character.new()
	if ga.get_or_add(HealthComponent) == null or ga.get_or_add(HealthComponent) != ga.get_component(HealthComponent):
		failures.append("get_or_add 应复用已有组件")
	if ga.get_or_add(NotAComponent) != null or ga.get_or_add(null) != null:
		failures.append("get_or_add 非组件脚本应返回 null")
	ga.remove_component(HealthComponent)
	if ga.has_component(HealthComponent):
		failures.append("remove_component 后不应再查到该组件")

	if failures.is_empty():
		print("CHECK OK")
		get_tree().quit(0)
	else:
		print("CHECK FAIL")
		for failure in failures:
			print("  - ", failure)
		get_tree().quit(1)


func applied_bool(value: Variant) -> bool:
	return bool(value)
