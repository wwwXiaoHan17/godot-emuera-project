extends Architecture
## Era 的 QFramework 架构入口。
##
## 自动加载短名为 [code]EraApp[/code]，统一注册 Model、System 和 Utility。[br]
## 游戏流程由继承 [AbstractCommand] 的命令组成，用 [method run_flow] 驱动：
## 命令的 [method AbstractCommand.execute] 返回下一个命令实例表示接力，返回 null 表示结束。

signal flow_finished



## 注册架构需要的 Model、System 和 Utility，由框架自动调用。
func init() -> void:
	register_utility(SaveUtility.new())
	register_utility(CharacterUtility.new())
	register_model(GameModel.new())
	register_system(ScreenSystem.new())


## 启动一串命令流程，逐个执行直到某个命令返回 null。
##
## [param first_command]： 第一个命令实例。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## EraApp.run_flow(TitleCommand.new())
## [/codeblock]
func begin_first_command(command: AbstractEventCommand) -> void:
	var current: AbstractEventCommand = command
	while current != null:
		current = await send_command(current) as AbstractEventCommand
	flow_finished.emit()

func send_event_command(command: AbstractEventCommand)->void:
	send_command(command)
