extends AbstractViewBuilder

class_name FluentPanelBuilder

## 只有当父类节点为[Control]时生效
func position(x: float = 0, y: float = 0)->FluentPanelBuilder:
	property_setters.append(func(container:PanelContainer):container.position = Vector2(x, y))
	return self

## 只有当父类节点为[Control]时生效
func size(x: float = 0, y: float = 0)->FluentPanelBuilder:
	property_setters.append(func(container:PanelContainer):container.size = Vector2(x, y))
	return self

func build():	
	return apply_properties(build_children(PanelContainer.new()))
