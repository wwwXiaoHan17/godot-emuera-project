extends Node
## 校验组件与 spawn 的兜底行为。
##
## 覆盖空脚本组件在 duplicate_for_spawn 时警告并跳过，spawn 也会跳过复制失败的组件并继续。[br]
## 成功时打印 CHECK OK 并退出码 0，失败时打印 CHECK FAIL 并退出码 1。


func _ready() -> void:
	var failures: Array[String] = []

	# 1) 空脚本组件：duplicate_for_spawn 警告并返回 null，spawn 跳过该组件并继续
	var ad_hoc := GDScript.new()
	ad_hoc.source_code = "extends EraCharacterComponent
"
	ad_hoc.reload()
	var ad_hoc_component := ad_hoc.new() as EraCharacterComponent
	if ad_hoc_component == null:
		failures.append("运行时脚本能实例化出组件")
	elif ad_hoc_component.duplicate_for_spawn() != null:
		failures.append("脚本缺 resource_path 时 duplicate_for_spawn 应返回 null（并警告）")
	var ad_hoc_host := Character.new()
	ad_hoc_host.components = [ad_hoc_component]
	var ad_hoc_spawn := ad_hoc_host.spawn(&"ad_hoc_spawn")
	if ad_hoc_spawn == null:
		failures.append("spawn 应跳过复制失败的组件并继续")
	elif not ad_hoc_spawn.components.is_empty():
		failures.append("复制失败的组件不应出现在 spawn 实例里，实际 %d 个" % ad_hoc_spawn.components.size())
	var file_host := Character.new()
	file_host.components = [HealthComponent.new()]
	if file_host.spawn(&"file_spawn").components.size() != 1:
		failures.append("正常脚本组件 spawn 后应保留 1 个")

	if failures.is_empty():
		print("CHECK OK")
		get_tree().quit(0)
	else:
		print("CHECK FAIL")
		for failure in failures:
			print("  - ", failure)
		get_tree().quit(1)
