class_name FluentGridBuilder extends AbstractContainerBuilder

func columns(count:int)->FluentGridBuilder:
	property_setters.append(func(g:GridContainer): g.columns = maxi(1, count))
	return self

func separation(value:int)->FluentGridBuilder:
	property_setters.append(func(g:GridContainer):
		g.add_theme_constant_override("h_separation", value)
		g.add_theme_constant_override("v_separation", value)
	)
	return self


func build():	
	return apply_properties(build_children(GridContainer.new()))
