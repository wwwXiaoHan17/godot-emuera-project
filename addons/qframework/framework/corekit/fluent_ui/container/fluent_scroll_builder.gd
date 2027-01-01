class_name FluentScrollBuilder extends AbstractViewBuilder
## ScrollContainer构造器。
##
## 在Godot中，ScrollContainer需要一个容器节点作为子节点，承载后续的UI排放职责。
##
## ScrollContainer本身只提供滑动功能。


func build():
	return apply_properties(build_children(ScrollContainer.new()))
