class_name DemoSystem
extends AbstractSystem
## DemoSystem, 空 System 壳（S1 骨架验证用）
##
## 只验证 Architecture 的 System 注册 / 生命周期链路（init 在挂树后由
## [EraArch] 触发）。具体系统（日循环等）后续阶段按需替换或补充。


func get_system_name() -> String:
	return "Demo"


func init() -> void:
	pass
