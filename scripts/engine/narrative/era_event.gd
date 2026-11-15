class_name EraEvent
extends RefCounted
## EraEvent, 事件内容的基类
##
## 每个事件脚本 extends EraEvent，基本写法如下:
## [codeblock]
## func run() -> GDScript:
##     var game := EraArchitecture.instance.game_model
##     Era.print("第 %d 天" % game.day)
##     return 下一个事件的脚本   # 引擎接着跑它
##     return null             # 如果返回 null，则流程结束
## [/codeblock]
## 这里什么逻辑都不放，只规定形状。数据从 QF 层取（Model / System），引擎不再打包上下文。

func run() -> GDScript:
	return null
