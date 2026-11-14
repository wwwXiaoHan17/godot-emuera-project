@abstract
class_name AbstractViewBuilder

var child_builders:Array[AbstractViewBuilder] = []

var property_setters:Array[Callable] = []

func apply_properties(node):
	for property_setter in property_setters:
		property_setter.call(node)
	return node

## [local patch my-test 2026-11-14] 参数去掉静态类型并支持数组：
## GDScript 子类覆写要求参数类型与父类一致，若参数保持 AbstractViewBuilder，
## Era 链式层无法让 child 接受 builder 数组（2026-11-14 grill 决策）。
func child(child_builder):
	if child_builder is Array:
		for one in child_builder:
			child(one)
		return self
	child_builders.append(child_builder)
	return self
	
func build_children(parent):
	for child_builder in child_builders:
		parent.add_child(child_builder.build())
	return parent
	
func on_build(_on_build:Callable):
	property_setters.append(_on_build)
	return self
	
func for_each(_data_list:Array,_on_each:Callable):
	
	for data in _data_list:
		child(_on_each.call(data))
	
	return self
	
func name(_name:String):
	property_setters.append(func(n:Node):n.name = _name)
	return self
	
func parent(_parent:Node):
	property_setters.append(func(n:Node):_parent.add_child(n))
	return self
	
func h_size_expand_fill():
	property_setters.append(func(v:Control):v.size_flags_horizontal = Control.SIZE_EXPAND_FILL)
	return self
	
func min_size(w:float,h:float):
	var property_setter = func(v:Control): v.custom_minimum_size = Vector2(w,h)
	property_setters.append(property_setter)
	return self
	
func hide():
	property_setters.append(func(n:Control):n.hide())
	return self
	
@abstract
func build()
