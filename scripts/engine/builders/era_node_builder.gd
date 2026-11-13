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
