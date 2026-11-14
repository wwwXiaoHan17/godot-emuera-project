class_name EraArch
extends Architecture
## EraArch, Era 的 QFramework 架构层（Model / System / Utility 的挂载点）
##
## 由 [Era] 自动加载在 [code]_ready()[/code] 里实例化为子节点（不改 project.godot，
## 避开用户 WIP），全局访问 [code]EraArch.instance[/code]。生命周期随 Era 常驻。
## [br][br]
## 读态统一走 [code]EraArch.instance.get_model("Game")[/code]；
## 事件侧从 S2 起由 [code]context.model("Game")[/code] 转发到这里。
## [br][br]
## 注册 [GameModel]、空 System 壳 [DemoSystem]、口上调度 [KojoSystem]、
## [SaveUtility]（存档读写）与 [CharacterUtility]（角色装配）；
## Save / Load 命令不常驻，按需 [code]SaveGameCommand.new(slot)[/code] 后
## [code]send_command[/code] 执行。

## 全局单例引用（Era._ready 挂载时写入；进程内唯一，随自动加载常驻）。
static var instance: EraArch


func init() -> void:
	register_model(GameModel.new())
	register_system(DemoSystem.new())
	register_system(KojoSystem.new())
	register_utility(SaveUtility.new())
	register_utility(CharacterUtility.new())
