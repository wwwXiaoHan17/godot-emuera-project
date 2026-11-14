@abstract
extends AbstractViewBuilder
## EraNodeBuilder，Era 链式 builder 基类。
##
## 只收集与命令式 API 完全相同的数据字典（[method to_item]），不自己造节点；
## 节点提交统一走 [code]Era.show / Era.screen[/code]（era.gd 的 _commit_* 助手），
## 所以旧 begin_/end_ 与新链式走的是同一条提交路径。
## [br][br]
## [code]child()[/code] 单参数、[code]for_each(data, cb)[/code] 循环、[code]on_build(cb)[/code]
## 逃生舱都直接继承 [code]AbstractViewBuilder[/code]。
## [br][br]
## [b]on_build / 属性回调语义[/b]：只对 [code]Era.show[/code] 顶层提交出来的产物节点回调
## （apply_properties）；叶子嵌在容器内时没有独立节点、不回调。

@abstract
func to_item() -> Dictionary

## AbstractViewBuilder.build() 的 Era 语义：不产节点，返回数据字典。
## 真正的节点提交走 [code]Era.show / Era.screen[/code]。
func build():
	return to_item()


## 是否已被消费：作为孩子挂进父 builder（[method child]），或经
## [code]Era.show / Era.screen[/code] 提交。
## 裸写 [code]Era.text(...)[/code] 从不提交是常见笔误（spec 静默不显示），
## 所以从未消费的 spec 在 PREDELETE 时推一条警告。
var _consumed := false


func is_consumed() -> bool:
	return _consumed


## 消费标记（递归孩子）；[code]Era.show / Era.screen[/code] 提交与 [method child]
## 挂靠时调用。父 builder 被丢弃时只警告父（孩子已随挂靠消费）。
func _mark_consumed() -> void:
	_consumed = true
	for child in child_builders:
		if child != null and child.has_method("_mark_consumed"):
			child._mark_consumed()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and not _consumed:
		push_warning("Era：有 builder spec 从未提交就被丢弃——Era.text/btn/… 只是描述，要用 Era.show/screen 提交")


## QFramework 单参 [code]child[/code] 的 Era 覆写：收单个 builder，或 builder 数组
## （数组元素逐个挂入，null 跳过）——与 [method Era.screen] 的收法同形。
## 孩子挂进来即视为已消费（随本 builder 的提交/丢弃同进退）。
func child(children):
	if children == null:
		return self
	if children is Array:
		for one in children:
			child(one)
		return self
	if children is Object and children.has_method("_mark_consumed"):
		children._mark_consumed()
	return super(children)
