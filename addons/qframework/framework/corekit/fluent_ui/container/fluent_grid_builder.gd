class_name FluentGridBuilder extends AbstractViewBuilder

func columns(count:int)->FluentGridBuilder:
	property_setters.append(func(g:GridContainer): g.columns = maxi(1, count))
	return self

func separation(value:int)->FluentGridBuilder:
	property_setters.append(func(g:GridContainer):
		g.add_theme_constant_override("h_separation", value)
		g.add_theme_constant_override("v_separation", value)
	)
	return self

## 只有当父类节点为[Control]时生效
func position(x: float = 0, y: float = 0)->FluentGridBuilder:
	property_setters.append(func(g:GridContainer):g.position = Vector2(x, y))
	return self

## 只有当父类节点为[Control]时生效
func size(x: float = 0, y:float = 0)->FluentGridBuilder:
	property_setters.append(func(g:GridContainer): g.size = Vector2(x, y))
	return self

func build():	
	return apply_properties(build_children(GridContainer.new()))
