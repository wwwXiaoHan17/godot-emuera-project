class_name RelationEntry
extends Resource
## 一条关系条目。
##
## 记录本角色对某个目标角色的好感值和定向称呼，直接挂在 [RelationComponent.relations] 里。

@export var target: StringName
@export var relation: int = 0
@export var call_name: String = ""
