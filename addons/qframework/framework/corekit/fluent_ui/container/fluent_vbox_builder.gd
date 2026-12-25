extends AbstractViewBuilder

class_name FluentVBoxBuilder

func separation(value:int)->FluentVBoxBuilder:
	property_setters.append(func(box:VBoxContainer): box.add_theme_constant_override("separation", value))
	return self

## 只有当父类节点为[Control]时生效
func position(x: float = 0, y: float = 0)->FluentVBoxBuilder:
	property_setters.append(func(box:VBoxContainer):box.position = Vector2(x, y))
	return self

## 只有当父类节点为[Control]时生效
func size(x: float = 0, y:float = 0)->FluentVBoxBuilder:
	property_setters.append(func(box:VBoxContainer): box.size = Vector2(x, y))
	return self

func build():	
	return apply_properties(build_children(VBoxContainer.new()))
