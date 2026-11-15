class_name EraArchitecture
extends Architecture
## EraArchitecture, Era 的 QFramework 架构层（Model / System / Utility 的挂载点）
##
## 由 [Era] 自动加载在 [code]_ready()[/code] 里实例化为子节点（不改 project.godot，
## 避开用户 WIP），全局访问 [code]EraArchitecture.instance[/code]。生命周期随 Era 常驻。
## [br][br]
## 内容侧统一从两个类型化访问器取数：
## [codeblock]
## var game := EraArchitecture.instance.game_model
## var kojo := EraArchitecture.instance.kojo_system
## [/codeblock]
## 注册 [GameModel]、System 壳 [DemoSystem]、口上调度 [KojoSystem]、
## [SaveUtility]（存档读写）与 [CharacterUtility]（角色装配）；
## Save / Load 命令不常驻，按需 [code]SaveGameCommand.new(slot)[/code] 后
## [code]send_command[/code] 执行。

## 全局单例引用（Era._ready 挂载时写入；进程内唯一，随自动加载常驻）。
static var instance: EraArchitecture

## 类型化访问器：内容侧读态只走这两个入口（QF：Controller 直接取 Model / System）。
var game_model: GameModel:
	get:
		return get_model(GameModel.NAME) as GameModel

var kojo_system: KojoSystem:
	get:
		return get_system(KojoSystem.NAME) as KojoSystem


func init() -> void:
	register_model(GameModel.new())
	register_system(DemoSystem.new())
	register_system(KojoSystem.new())
	register_utility(SaveUtility.new())
	register_utility(CharacterUtility.new())
