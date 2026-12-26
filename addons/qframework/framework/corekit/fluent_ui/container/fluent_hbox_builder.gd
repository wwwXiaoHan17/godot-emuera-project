class_name FluentHBoxBuilder extends AbstractViewBuilder

func separation(value:int)->FluentHBoxBuilder:
	property_setters.append(func(box:HBoxContainer): box.add_theme_constant_override("separation", value))
	return self

## 只有当父类节点为[Control]时生效
func position(x: float = 0, y: float = 0)->FluentHBoxBuilder:
	property_setters.append(func(box:HBoxContainer):box.position = Vector2(x, y))
	return self

## 只有当父类节点为[Control]时生效
func size(x: float = 0, y:float = 0)->FluentHBoxBuilder:
	property_setters.append(func(box:HBoxContainer): box.size = Vector2(x, y))
	return self

func build():	
	return apply_properties(build_children(HBoxContainer.new()))
