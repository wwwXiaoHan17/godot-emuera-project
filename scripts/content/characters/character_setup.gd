class_name CharacterSetup
extends RefCounted
## CharacterSetup, 装配助手（静态兼容壳）
##
## 实现已迁入 [CharacterUtility]（QFramework Utility 层，注册名 "Character"）；
## 这里保留静态转发，旧调用点（事件/调试/校验脚本）零改动。
## 新代码请走 [code](EraArchitecture.instance.get_utility(CharacterUtility.NAME) as CharacterUtility).ensure(...)[/code]。


## 确保角色表里有玩家/女儿/女仆；语义见 [method CharacterUtility.ensure]。
## 架构层还没挂载时警告并原样返回（不吞调用方的问题）。
static func ensure(book: CharacterBook) -> CharacterBook:
	var utility := EraArchitecture.instance.get_utility(CharacterUtility.NAME) as CharacterUtility if EraArchitecture.instance != null else null
	if utility == null:
		push_warning("CharacterSetup.ensure：CharacterUtility 还没挂载，返回原角色表")
		return book
	return utility.ensure(book)
