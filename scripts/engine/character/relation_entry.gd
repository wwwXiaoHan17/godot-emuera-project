class_name RelationEntry
extends Resource
## 一个角色对另一个角色的关系。
##
## 关系是“我”对“别人”的一条出边，包含好感值和“我”对别人的称呼。[br]
## 称呼留空时按顺序回退：对方默认称呼、对方真名、"-"。回退逻辑由 [method Character.name_for] 处理。

## 目标角色 id，例如 &"player"。
@export var target: StringName
## 好感/信赖值。
@export var relation: int = 0
## 我对目标的称呼。空串表示使用对方默认称呼。
@export var callname: String = ""


## 复制一条独立的关系条目，逐项复制 target、relation 和 callname。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 原件 := RelationEntry.new()
## 原件.target = &"player"
## 原件.relation = 42
## 原件.callname = "主人"
## var 副本 := 原件.duplicate_entry()
## [/codeblock]
func duplicate_entry() -> RelationEntry:
	var copy := RelationEntry.new()
	copy.target = target
	copy.relation = relation
	copy.callname = callname
	return copy
